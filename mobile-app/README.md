# Tumbuhkan — Frontend Flutter (IoT Monitoring Hidroponik)

Aplikasi mobile Flutter untuk monitoring & kontrol sistem hidroponik IoT **Tumbuhkan** dengan 4 modul utama:

1. **Sensor Monitoring** (read-only): pH, TDS, suhu air, suhu udara, kelembapan, LDR, jarak air, aliran air + grafik tren (`day` / `week` / `month`).
2. **Actuator Control**: toggle ON/OFF (`LED`, `FAN`) dan pompa berbasis durasi dalam detik -> dikonversi otomatis ke milidetik (`PH_UP`, `AB_MIX`, `PH_DOWN`, `PUMP`), plus status terkini dan riwayat.
3. **Growth Log** (read-only): daftar riwayat deteksi fase pertumbuhan dari database beserta detail gambar `annotated_image_url` dan `image_url`.
4. **Disease Log** (read-only): daftar riwayat deteksi penyakit dengan filter dropdown berdasarkan `disease_class` serta badge berbeda untuk `healthy` vs penyakit.

## Cara Menjalankan

```bash
cd mobile-app
flutter pub get
flutter run
```

## Berpindah dari Dummy Data ke Backend FastAPI Asli

Buka [`lib/services/api_config.dart`](lib/services/api_config.dart) lalu ubah:

```dart
static String baseUrl = 'http://<ip-server>:8000/api/v1';
static bool useDummyData = false;
```

Seluruh service (`SensorService`, `ActuatorService`, `GrowthService`, `DiseaseService`) menggunakan signature method yang sama untuk mode dummy maupun real API.
