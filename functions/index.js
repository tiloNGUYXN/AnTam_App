const { onCall, HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

admin.initializeApp();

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

exports.resetPasswordWithVerifiedPhone = onCall(
  { region: "asia-southeast1" },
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
