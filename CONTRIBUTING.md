# Contributing to DompetMe

Terima kasih sudah tertarik berkontribusi pada **DompetMe**! Semua bentuk kontribusi sangat diterima — mulai dari laporan bug, ide fitur, terjemahan bahasa, perbaikan UI/UX, hingga pull request kode.

## Cara Berkontribusi

1. **Laporkan Bug atau Usulkan Fitur**
   - Buka [GitHub Issues](https://github.com/zuperdinzzz/dompetme/issues) dan jelaskan secara singkat langkah reproduksi bug, perangkat/OS yang dipakai (Android, Linux, atau Windows), dan versi aplikasi.

2. **Fork & Siapkan Lingkungan Pengembangan**
~~~bash
git clone https://github.com/USERNAME_ANDA/dompetme.git
cd dompetme
flutter pub get
~~~

3. **Buat Branch Baru**
~~~bash
git checkout -b feat/nama-fitur-singkat
~~~

4. **Periksa Kode Sebelum Commit**
~~~bash
flutter analyze --no-fatal-infos
flutter build linux --release   # opsional jika menggunakan Linux
~~~

5. **Kirim Pull Request**
   - Pastikan tidak ada file sensitif (`.jks`, `.keystore`, token, atau client secret OAuth) yang ikut ter-commit.
   - Jelaskan perubahan yang Anda buat secara ringkas dan jelas pada deskripsi Pull Request.

## Area Kontribusi yang Disambut Baik
- **Terjemahan Bahasa**: Tambah atau sempurnakan teks di `lib/utils/app_strings.dart`.
- **UI/UX & Aksesibilitas**: Perbaiki kontras, label screen reader, dan kenyamanan navigasi keyboard desktop.
- **Fitur Keuangan**: Pengembangan laporan/grafik, kategori kustom, atau penyempurnaan parser input cepat di `lib/utils/quick_parser.dart`.
- **Dokumentasi**: Panduan instalasi atau tips self-host dengan Tailscale/LAN.

## Lisensi Kontribusi
Dengan mengirimkan kontribusi ke repository ini, Anda setuju bahwa kontribusi Anda dilisensikan di bawah [MIT License](LICENSE).
