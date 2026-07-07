# Logbook 010

Aplikasi Flutter untuk pencatatan logbook harian dengan fitur autentikasi, penyimpanan data, dan Vision (pengolahan citra digital/PCD) menggunakan OpenCV.

## Prasyarat

Pastikan tools berikut sudah terpasang:

1. Flutter SDK (stable) dan Dart SDK yang kompatibel.
2. Android Studio + Android SDK (untuk target Android).
3. Android NDK (dibutuhkan oleh OpenCV native build).
4. Android CMake + Ninja (dibutuhkan oleh OpenCV native build).
5. Device Android fisik / emulator, atau target Windows/Web.

## Konfigurasi Environment

Project ini membutuhkan file .env di root project.

1. Buat file .env dari template:

```bash
cp .env.example .env
```

Untuk Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

2. Isi nilai di file .env sesuai environment Anda (terutama MONGODB_URI).

## Instalasi Dependency

Jalankan dari root project:

```bash
flutter pub get
```

## Menjalankan Aplikasi

1. Cek daftar device:

```bash
flutter devices
```

2. Jalankan aplikasi sesuai target:

Android:

```bash
flutter run -d <device_id_android>
```

Windows:

```bash
flutter run -d windows
```

Web (Chrome):

```bash
flutter run -d chrome
```

## Catatan Khusus OpenCV (Android)

Jika build Android gagal karena NDK/Ninja tidak ditemukan, set environment variable berikut sebelum run:

```powershell
$env:ANDROID_SDK_ROOT="D:\Android\Sdk"
$env:ANDROID_HOME="D:\Android\Sdk"
$env:ANDROID_NDK_HOME="D:\Android\Sdk\ndk\28.2.13676358"
$env:PATH="$env:PATH;D:\Android\Sdk\platform-tools;D:\Android\Sdk\ndk\28.2.13676358;D:\Android\Sdk\cmake\3.22.1\bin"
```

Lalu ulangi:

```bash
flutter run -d <device_id_android>
```

## Menjalankan Test

```bash
flutter test
```

Untuk test spesifik:

```bash
flutter test test/connection_test.dart
```
