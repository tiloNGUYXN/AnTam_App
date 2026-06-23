# Ket noi ESP32 voi app An Tam

Tai lieu nay dung cho firmware PlatformIO o `C:\TH_flutter\AI` va Firebase project `antam-de662`.

## 1. Lay ma thiet bi trong app

1. Dang ky/dang nhap tai khoan vai tro `Cha me / Nguoi cao tuoi`.
2. Vao man hinh QR lien ket hoac xem document `users/{elderUid}` tren Firestore.
3. Ghi lai field `device_id`, vi du `AT-A1B2C3`.

ESP32 phai gui dung `device_id` nay thi app moi hien du lieu cho dung nguoi cao tuoi.

## 2. Cau hinh Firebase Function

Sao chep file mau va tao file `functions/.env`:

```powershell
Copy-Item C:\TH_flutter\AnTam_App\functions\.env.example C:\TH_flutter\AnTam_App\functions\.env
```

Sua `functions/.env`:

```env
ESP32_DEVICE_KEY=doi-mot-ma-bi-mat-dai-va-kho-doan
```

Deploy Function:

```powershell
cd C:\TH_flutter\AnTam_App
cd functions
npm ci
cd ..
firebase deploy --only functions:ingestEsp32Vitals
```

Endpoint sau khi deploy:

```text
https://asia-southeast1-antam-de662.cloudfunctions.net/ingestEsp32Vitals
```

## 3. Cau hinh firmware ESP32

Sao chep file mau:

```powershell
Copy-Item C:\TH_flutter\AI\src\secrets.example.h C:\TH_flutter\AI\src\secrets.h
```

Sua `C:\TH_flutter\AI\src\secrets.h`:

```cpp
#define WIFI_SSID "TEN_WIFI"
#define WIFI_PASSWORD "MAT_KHAU_WIFI"
#define ANTAM_DEVICE_ID "AT-A1B2C3"
#define ANTAM_DEVICE_KEY "doi-mot-ma-bi-mat-dai-va-kho-doan"
#define ANTAM_API_URL "https://asia-southeast1-antam-de662.cloudfunctions.net/ingestEsp32Vitals"
```

`ANTAM_DEVICE_KEY` phai trung voi `ESP32_DEVICE_KEY`.

## 4. Upload firmware

```powershell
cd C:\TH_flutter\AI
C:\Users\Admin\.platformio\penv\Scripts\pio.exe run -t upload
C:\Users\Admin\.platformio\penv\Scripts\pio.exe device monitor
```

Neu may da them PlatformIO vao PATH, co the dung lenh ngan `pio run -t upload`.

Serial Monitor nen hien:

```text
WiFi OK, IP: ...
Gui An Tam HTTP 200: {"ok":true,...}
```

## 5. Test endpoint khong can ESP32

Thay `AT-A1B2C3` va key cho dung:

```powershell
curl.exe -X POST "https://asia-southeast1-antam-de662.cloudfunctions.net/ingestEsp32Vitals" `
  -H "Content-Type: application/json" `
  -H "x-device-key: doi-mot-ma-bi-mat-dai-va-kho-doan" `
  -d "{\"device_id\":\"AT-A1B2C3\",\"heart_rate\":78,\"spo2\":97,\"fall_detected\":false}"
```

Neu thanh cong, Firestore se co document moi trong `health_metrics`. App Flutter dang nghe collection nay nen man hinh bao cao suc khoe se cap nhat realtime.

## 6. Du lieu ESP32 gui len

Firmware gui cac field chinh:

```json
{
  "device_id": "AT-A1B2C3",
  "heart_rate": 78,
  "spo2": 97,
  "fall_detected": false,
  "accel_magnitude": 16320.5,
  "motion_label": "STANDING (Dung yen)",
  "device_name": "ESP32 MAX30100 MPU6050"
}
```

Function se:

- Luu chi so vao `health_metrics`.
- Cap nhat trang thai online vao `devices/{device_id}`.
- Tao `alerts` neu phat hien te nga.
- Tao `alerts` neu SpO2/nhip tim/huyet ap vuot nguong nguy hiem.
- Dung cooldown de tranh tao qua nhieu canh bao lien tiep.
