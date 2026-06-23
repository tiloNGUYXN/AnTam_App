const crypto = require("crypto");
const { onCall, onRequest, HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

admin.initializeApp();

const REGION = "asia-southeast1";
const FALL_ALERT_COOLDOWN_MS = 5 * 60 * 1000;
const HEALTH_ALERT_COOLDOWN_MS = 10 * 60 * 1000;

function normalizeLocalPhone(input) {
  const cleaned = String(input || "").replace(/[\s.-]/g, "");

  if (cleaned.startsWith("+84") && cleaned.length >= 11) {
    return `0${cleaned.slice(3)}`;
  }

  if (cleaned.startsWith("84") && cleaned.length >= 10) {
    return `0${cleaned.slice(2)}`;
  }

  if (cleaned.startsWith("0") && cleaned.length >= 10) {
    return cleaned;
  }

  return null;
}

function toVietnamE164(localPhone) {
  if (!localPhone || !localPhone.startsWith("0")) return null;
  const nationalNumber = localPhone.slice(1);
  if (nationalNumber.length < 9) return null;
  return `+84${nationalNumber}`;
}

async function findUserRecordByPhone(phoneRaw) {
  const accountEmail = `${phoneRaw}@antam.com`.toLowerCase();
  const db = admin.firestore();

  // Uu tien Firestore vi app luu profile users voi phone khi dang ky.
  const phoneSnapshot = await db
    .collection("users")
    .where("phone", "in", [phoneRaw, toVietnamE164(phoneRaw)])
    .limit(1)
    .get();

  if (!phoneSnapshot.empty) {
    const doc = phoneSnapshot.docs[0];
    return admin.auth().getUser(doc.id);
  }

  const emailSnapshot = await db
    .collection("users")
    .where("email", "==", accountEmail)
    .limit(1)
    .get();

  if (!emailSnapshot.empty) {
    const doc = emailSnapshot.docs[0];
    return admin.auth().getUser(doc.id);
  }

  return admin.auth().getUserByEmail(accountEmail);
}

function setCorsHeaders(res) {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type, x-device-key");
}

function jsonResponse(res, status, data) {
  return res.status(status).json(data);
}

function readBody(req) {
  if (Buffer.isBuffer(req.body)) return JSON.parse(req.body.toString("utf8"));
  if (req.body && typeof req.body === "object") return req.body;
  if (typeof req.body === "string" && req.body.trim()) {
    return JSON.parse(req.body);
  }
  return {};
}

function secretsEqual(provided, expected) {
  if (!provided || !expected) return false;
  const providedBuffer = Buffer.from(String(provided));
  const expectedBuffer = Buffer.from(String(expected));
  if (providedBuffer.length !== expectedBuffer.length) return false;
  return crypto.timingSafeEqual(providedBuffer, expectedBuffer);
}

function verifyDeviceKey(req) {
  const expectedKey = process.env.ESP32_DEVICE_KEY;
  if (!expectedKey) {
    const error = new Error("ESP32_DEVICE_KEY is not configured.");
    error.status = 500;
    throw error;
  }

  const providedKey = req.get("x-device-key");
  if (!secretsEqual(providedKey, expectedKey)) {
    const error = new Error("Invalid device key.");
    error.status = 401;
    throw error;
  }
}

function normalizeDeviceId(input) {
  const value = String(input || "").trim().toUpperCase();
  if (!value) return "";
  const normalized = value.startsWith("AT-")
    ? value
    : `AT-${value.substring(0, 6)}`;
  return /^AT-[A-Z0-9_-]{3,32}$/.test(normalized) ? normalized : "";
}

function optionalNumber(input, min, max) {
  if (input === undefined || input === null || input === "") return null;
  const value = Number(input);
  if (!Number.isFinite(value) || value < min || value > max) return null;
  return value;
}

function optionalInt(input, min, max) {
  const value = optionalNumber(input, min, max);
  return value === null ? null : Math.round(value);
}

function readBoolean(input) {
  if (input === true || input === 1 || input === "1") return true;
  if (typeof input === "string") return input.toLowerCase() === "true";
  return false;
}

function compact(data) {
  return Object.fromEntries(
    Object.entries(data).filter(([, value]) => value !== undefined)
  );
}

function readElderName(data) {
  return String(data.fullName || data.name || data.displayName || "Nguoi than");
}

function evaluateHealthRisk({ heartRate, spo2, systolic, diastolic }) {
  if (spo2 !== null && spo2 < 92) {
    return {
      level: "emergency",
      message: `SpO2 dang thap (${spo2}%). Can kiem tra ngay.`,
    };
  }

  if (heartRate !== null && (heartRate > 130 || heartRate < 50)) {
    return {
      level: "emergency",
      message: `Nhip tim bat thuong (${heartRate} bpm). Can kiem tra ngay.`,
    };
  }

  if (
    systolic !== null &&
    diastolic !== null &&
    (systolic >= 180 || diastolic >= 120)
  ) {
    return {
      level: "emergency",
      message: `Huyet ap rat cao (${systolic}/${diastolic}). Can kiem tra ngay.`,
    };
  }

  if (
    (spo2 !== null && spo2 < 94) ||
    (heartRate !== null && (heartRate > 110 || heartRate < 55)) ||
    (systolic !== null && diastolic !== null && (systolic >= 140 || diastolic >= 90))
  ) {
    return {
      level: "warning",
      message: "Chi so suc khoe can duoc theo doi them.",
    };
  }

  return { level: "normal", message: "" };
}

async function findElderByDeviceId(db, deviceId) {
  const snapshot = await db
    .collection("users")
    .where("device_id", "==", deviceId)
    .limit(1)
    .get();

  if (snapshot.empty) return null;
  const doc = snapshot.docs[0];
  return {
    uid: doc.id,
    data: doc.data() || {},
  };
}

function unpairedElder(deviceId) {
  return {
    uid: deviceId,
    data: {
      name: "Thiet bi ESP32 chua lien ket",
      role: "unpaired_device",
      device_id: deviceId,
    },
    paired: false,
  };
}

async function createCooldownAlert({
  db,
  deviceRef,
  deviceId,
  elderUid,
  elderName,
  field,
  cooldownMs,
  alert,
  sosEvent,
}) {
  const now = admin.firestore.Timestamp.now();
  const alertRef = db.collection("alerts").doc();
  const sosRef = sosEvent ? db.collection("sos_events").doc() : null;

  return db.runTransaction(async (transaction) => {
    const deviceDoc = await transaction.get(deviceRef);
    const lastAt = deviceDoc.exists ? deviceDoc.get(field) : null;
    const lastMs =
      lastAt && typeof lastAt.toMillis === "function" ? lastAt.toMillis() : 0;

    if (lastMs && now.toMillis() - lastMs < cooldownMs) {
      return { created: false };
    }

    transaction.set(
      deviceRef,
      {
        device_id: deviceId,
        elder_uid: elderUid,
        elder_name: elderName,
        [field]: now,
        updatedAt: now,
      },
      { merge: true }
    );

    if (sosRef && sosEvent) {
      transaction.set(
        sosRef,
        compact({
          ...sosEvent,
          id: sosRef.id,
          device_id: deviceId,
          elder_uid: elderUid,
          elder_name: elderName,
          status: "waiting",
          timestamp: now,
          createdAt: now,
        })
      );
    }

    transaction.set(
      alertRef,
      compact({
        ...alert,
        device_id: deviceId,
        elder_uid: elderUid,
        elder_name: elderName,
        sos_event_id: sosRef ? sosRef.id : undefined,
        status: "pending",
        isRead: false,
        pushQueued: true,
        timestamp: now,
        createdAt: now,
      })
    );

    return { created: true, alertId: alertRef.id, sosEventId: sosRef?.id };
  });
}

exports.ingestEsp32Vitals = onRequest(
  { region: REGION, maxInstances: 10 },
  async (req, res) => {
    setCorsHeaders(res);
    if (req.method === "OPTIONS") return res.status(204).send("");
    if (req.method !== "POST") {
      return jsonResponse(res, 405, { ok: false, error: "POST only." });
    }

    let body;
    try {
      verifyDeviceKey(req);
      body = readBody(req);
    } catch (error) {
      return jsonResponse(res, error.status || 400, {
        ok: false,
        error: error.message || "Invalid request.",
      });
    }

    const deviceId = normalizeDeviceId(body.device_id || body.deviceId);
    const heartRate = optionalInt(body.heart_rate ?? body.heartRate, 25, 240);
    const spo2 = optionalInt(body.spo2 ?? body.spO2, 50, 100);
    const systolic = optionalInt(body.systolic, 60, 260);
    const diastolic = optionalInt(body.diastolic, 30, 180);
    const fallDetected = readBoolean(body.fall_detected ?? body.fallDetected);
    const accelMagnitude = optionalNumber(
      body.accel_magnitude ?? body.accelMagnitude,
      0,
      100000
    );
    const motionLabel = String(body.motion_label || body.motionLabel || "").trim();

    if (!deviceId) {
      return jsonResponse(res, 400, { ok: false, error: "Invalid device_id." });
    }

    const hasVitals =
      heartRate !== null || spo2 !== null || systolic !== null || diastolic !== null;
    if (!hasVitals && !fallDetected) {
      return jsonResponse(res, 400, {
        ok: false,
        error: "No valid vitals or fall event supplied.",
      });
    }

    const hasRawHeartRate =
      body.heart_rate !== undefined && body.heart_rate !== null && body.heart_rate !== "" ||
      body.heartRate !== undefined && body.heartRate !== null && body.heartRate !== "";
    const hasRawSpo2 =
      body.spo2 !== undefined && body.spo2 !== null && body.spo2 !== "" ||
      body.spO2 !== undefined && body.spO2 !== null && body.spO2 !== "";

    if (hasRawHeartRate && heartRate === null) {
      return jsonResponse(res, 400, { ok: false, error: "Invalid heart_rate." });
    }
    if (hasRawSpo2 && spo2 === null) {
      return jsonResponse(res, 400, { ok: false, error: "Invalid spo2." });
    }

    const db = admin.firestore();
    const elder = (await findElderByDeviceId(db, deviceId)) || unpairedElder(deviceId);
    const paired = elder.paired !== false;

    const now = admin.firestore.Timestamp.now();
    const elderName = readElderName(elder.data);
    const risk = evaluateHealthRisk({ heartRate, spo2, systolic, diastolic });
    const healthMetric = compact({
      device_id: deviceId,
      elder_uid: elder.uid,
      elder_name: elderName,
      heart_rate: heartRate,
      heartRate,
      spo2,
      systolic,
      diastolic,
      fall_detected: fallDetected,
      motion_label: motionLabel || undefined,
      accel_magnitude: accelMagnitude,
      riskLevel: risk.level,
      risk_level: risk.level,
      alertMessage: risk.message || undefined,
      source: "esp32",
      device_name: String(body.device_name || "ESP32 MAX30100 MPU6050"),
      device_status: paired ? "paired" : "unpaired",
      measured_at: now,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    const metricRef = await db.collection("health_metrics").add(healthMetric);
    const deviceRef = db.collection("devices").doc(deviceId);
    await deviceRef.set(
      compact({
        device_id: deviceId,
        uid: elder.uid,
        elder_uid: elder.uid,
        elder_name: elderName,
        paired,
        pairing_status: paired ? "linked" : "unpaired",
        source: "esp32",
        last_seen_at: now,
        last_metric_id: metricRef.id,
        last_heart_rate: heartRate,
        last_spo2: spo2,
        last_fall_detected: fallDetected,
        updatedAt: now,
      }),
      { merge: true }
    );

    const result = {
      ok: true,
      device_id: deviceId,
      paired,
      metric_id: metricRef.id,
      alerts_created: [],
    };

    if (fallDetected) {
      const created = await createCooldownAlert({
        db,
        deviceRef,
        deviceId,
        elderUid: elder.uid,
        elderName,
        field: "last_fall_alert_at",
        cooldownMs: FALL_ALERT_COOLDOWN_MS,
        alert: {
          type: "SOS_EMERGENCY",
          event_type: "fall_detected",
          level: "emergency",
          title: "Canh bao te nga",
          message: `${elderName} co dau hieu te nga theo thiet bi ESP32.`,
          source: "esp32",
        },
        sosEvent: {
          type: "fall_detected",
          source: "esp32",
        },
      });
      if (created.created) result.alerts_created.push("fall_detected");
    }

    if (risk.level !== "normal") {
      const created = await createCooldownAlert({
        db,
        deviceRef,
        deviceId,
        elderUid: elder.uid,
        elderName,
        field: "last_health_alert_at",
        cooldownMs: HEALTH_ALERT_COOLDOWN_MS,
        alert: {
          type: "health_risk",
          level: risk.level,
          title: risk.level === "emergency" ? "Canh bao suc khoe khan cap" : "Canh bao suc khoe",
          message: risk.message,
          source: "esp32",
        },
      });
      if (created.created) result.alerts_created.push("health_risk");
    }

    return jsonResponse(res, 200, result);
  }
);

exports.resetPasswordWithVerifiedPhone = onCall(
  { region: REGION },
  async (request) => {
    let authPhone = request.auth && request.auth.token.phone_number;
    let authUid = request.auth && request.auth.uid;

    // Mot so thiet bi khong day phone_number vao callable auth token kip thoi.
    // Khi do Flutter gui idToken, backend tu verify de lay phone_number.
    if (!authPhone && request.data.idToken) {
      try {
        const decodedToken = await admin
          .auth()
          .verifyIdToken(String(request.data.idToken));
        authPhone = decodedToken.phone_number;
        authUid = decodedToken.uid;
      } catch (error) {
        throw new HttpsError(
          "unauthenticated",
          "Ma xac thuc OTP khong hop le hoac da het han."
        );
      }
    }

    if (!authPhone) {
      throw new HttpsError(
        "unauthenticated",
        "Vui long xac thuc OTP truoc khi doi mat khau."
      );
    }

    const phoneRaw = normalizeLocalPhone(request.data.phoneRaw);
    const phoneE164 = toVietnamE164(phoneRaw);
    const newPassword = String(request.data.newPassword || "");

    if (!phoneRaw || !phoneE164) {
      throw new HttpsError("invalid-argument", "So dien thoai khong hop le.");
    }

    if (newPassword.length < 6) {
      throw new HttpsError(
        "invalid-argument",
        "Mat khau moi can it nhat 6 ky tu."
      );
    }

    if (request.data.phoneE164 && request.data.phoneE164 !== phoneE164) {
      throw new HttpsError(
        "invalid-argument",
        "Dinh dang so dien thoai khong khop."
      );
    }

    if (authPhone !== phoneE164) {
      throw new HttpsError(
        "permission-denied",
        "So dien thoai OTP khong khop voi tai khoan can doi mat khau."
      );
    }

    let userRecord;
    try {
      userRecord = await findUserRecordByPhone(phoneRaw);
    } catch (error) {
      if (error.code === "auth/user-not-found") {
        throw new HttpsError(
          "not-found",
          "Khong tim thay tai khoan ung voi so dien thoai nay."
        );
      }
      throw error;
    }

    await admin.auth().updateUser(userRecord.uid, {
      password: newPassword,
    });

    // Xoa user tam tao boi Phone Auth neu no khac tai khoan email that.
    // Neu khong xoa, moi lan quen mat khau co the sinh ra user phone-only.
    if (authUid && authUid !== userRecord.uid) {
      await admin.auth().deleteUser(authUid).catch(() => null);
    }

    await admin.firestore().collection("notification_logs").add({
      type: "password_reset_by_phone_otp",
      user_uid: userRecord.uid,
      phone: phoneRaw,
      phone_e164: phoneE164,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      success: true,
      message: "Doi mat khau thanh cong.",
    };
  }
);
