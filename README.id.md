<div align="center">
  <img src="assets/icon.png" alt="Logo DompetMe" width="96" height="96" />
  <h1>DompetMe</h1>
  <p><a href="README.md">🇺🇸 English</a> • <strong>🇮🇩 Bahasa Indonesia</strong></p>
  <p><strong>Aplikasi Manajemen Keuangan Pribadi Local-First &amp; Self-Hosted</strong></p>
  <p>Berjalan native di <strong>Android</strong>, <strong>Linux</strong>, dan <strong>Windows</strong> dengan penyimpanan lokal pribadi — tanpa cloud pihak ketiga.</p>
  <p>
    <a href="https://dompetme-web.vercel.app/"><strong>Website</strong></a> •
    <a href="https://github.com/zuperdinzzz/dompetme/releases"><strong>Download (v1.5.0)</strong></a> •
    <a href="https://zuperdinzzz-blue.vercel.app/html/"><strong>Bio-in-Link</strong></a> •
    <a href="https://github.com/zuperdinzzz/dompetme"><strong>GitHub</strong></a>
  </p>
</div>

---

## Tentang DompetMe

**DompetMe** adalah aplikasi pencatat keuangan pribadi gratis dan open-source yang menyimpan seluruh data langsung di perangkat Anda. Pada **Android**, aplikasi ini dapat berperan sebagai host lokal di jaringan Wi-Fi atau VPN privat (**Tailscale**), sehingga aplikasi desktop (**Linux & Windows**) dapat melakukan sinkronisasi dua arah langsung ke HP Anda.

---

## Fitur Utama

### 1. Pencatatan Keuangan, Dompet & Aset
- **5 Menu Utama Rapi**: **Beranda**, **Transaksi**, **Analitik**, **Aset** *(icon dompet)*, dan **Pengaturan** — dengan tombol **Catat (`+`)** di bar atas tepat setelah tombol Mode Gelap.
- **Aksi Cepat & Catat Cepat**: 3 tombol besar di Beranda (**Keluar**, **Masuk**, **Transfer**) serta input teks singkat seperti `"kopi 25rb"` atau `"gaji 8jt"`.
- **Warna Dompet Kustom**: Pilih warna sendiri saat tambah/edit dompet; warna tampil konsisten di kartu Beranda, daftar Transaksi, Aset, Pengaturan, dan Laporan.
- **Edit & Hapus Lengkap**: Ketuk transaksi, dompet, kantong, anggaran, target tabungan, emas, utang/piutang, atau transaksi rutin untuk mengedit atau menghapus kapan saja.
- **Kantong, Target & Tabungan Emas**: Pos anggaran bulanan dengan peringatan saldo menipis, target tabungan bertahap, serta aset emas yang otomatis masuk ke **Net Worth**.
- **Utang, Piutang & Jadwal Rutin**: Pembayaran cicilan bertahap hingga lunas serta transaksi berulang otomatis saat jatuh tempo.
- **Pencarian, Filter & Ekspor**: Cari riwayat, filter tipe, **Ekspor CSV**, dan **Backup & Restore JSON**.

### 2. Analitik & Laporan PDF
- **Submenu Analitik**: Pemilih **Bulan/Tahun**, toggle **Bulanan / Tahunan**, KPI ringkas, grafik batang arus kas, grafik donut kategori, dan Top 5 pengeluaran terbesar.
- **Submenu Laporan**: Ringkasan arus kas, ringkasan per dompet (mengikuti warna dompet), daftar transaksi periode terpilih, dan tombol **Cetak / Simpan PDF**.

### 3. Keamanan, Privasi & Tampilan
- **Tipografi Modern**: Font UI **Plus Jakarta Sans** dipadukan dengan angka **`0` titik tengah (`JetBrains Mono`)**.
- **Kunci Sidik Jari & PIN**: Mendukung biometrik Android / Windows Hello dengan *auto-lock*, serta PIN 4–6 digit.
- **Mode Privasi**: Sembunyikan seluruh nominal saldo dengan satu ketukan.
- **Akun Google & Akun Lokal**: Masuk dengan akun Google atau tetap offline dengan profil lokal.
- **Token Self-Host Unik**: Setiap perangkat otomatis membuat token acak unik yang bisa diacak ulang kapan saja.
- **Mode Gelap Permanen & Auto Update**: Pilihan tema tersimpan setelah aplikasi ditutup dan notifikasi update otomatis muncul saat ada rilis baru.

---

## Bahasa yang Didukung

Ke-10 bahasa dapat diganti kapan saja melalui menu **Pengaturan → Bahasa**. Format mata uang dan kategori bawaan otomatis ikut berubah dengan ikon bendera vektor bawaan.

| Bendera | Bahasa | Kode | Mata Uang | Catatan |
|:---:|---|:---:|:---:|---|
| 🇺🇸 | English | `en` | `$` | Default |
| 🇮🇩 | Bahasa Indonesia | `id` | `Rp` | — |
| 🇲🇾 | Bahasa Melayu | `ms` | `RM` | — |
| 🇸🇦 | العربية (Arab) | `ar` | `SAR` | Tata letak RTL otomatis |
| 🇨🇳 | 中文 (Mandarin) | `zh` | `¥` | — |
| 🇯🇵 | 日本語 (Jepang) | `ja` | `¥` | — |
| 🇰🇷 | 한국어 (Korea) | `ko` | `₩` | — |
| 🇪🇸 | Español (Spanyol) | `es` | `€` | — |
| 🇫🇷 | Français (Prancis) | `fr` | `€` | — |
| 🇩🇪 | Deutsch (Jerman) | `de` | `€` | — |

---

## Cara Menggunakan Sinkronisasi Self-Host

1. Pastikan HP **Android** dan PC (**Linux / Windows**) berada di **Wi-Fi yang sama** atau terhubung lewat **Tailscale**.
2. Di **DompetMe Android**: buka **Pengaturan** → aktifkan **Self-Host Server (Android)** → catat **Alamat Host** dan **Token Unik** di layar.
3. Di **DompetMe Desktop (Linux / Windows)**: buka **Pengaturan** → pada bagian **Sinkronisasi ke Host Android**, masukkan **Alamat Host** dan **Token** tersebut → klik **Sync 2-Arah Sekarang**.

---

## Instalasi

Unduh rilis terbaru di halaman **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)**.

### 1. Android (`.apk`)
*Android 6.0 ke atas*

1. Buka **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)** di browser HP Android.
2. Unduh file **`dompetme-android-v1.5.0.apk`**.
3. Ketuk file APK → izinkan **Install dari sumber tidak dikenal** jika diminta → ketuk **Install**.

> **Tips:** Update berikutnya dapat langsung menimpa versi lama tanpa menghapus data. Jika beralih dari build lama dengan tanda tangan berbeda, lakukan **Backup JSON** (atau **Sync** ke Desktop) sekali sebelum memasang ulang.

### 2. Windows (`.exe`)
*Windows 10 / 11 (64-bit)*

1. Unduh **`dompetme-windows-x64-v1.5.0.zip`**.
2. **Ekstrak seluruh isi ZIP** ke satu folder (pastikan `dompetme.exe` tetap bersama semua file `.dll` dan folder `data/`).
3. Jalankan **`dompetme.exe`** *(jika muncul SmartScreen, klik **More info → Run anyway**)*.

### 3. Linux (x86_64)
~~~bash
mkdir -p ~/dompetme-app
tar -xzf dompetme-linux-x64-v1.5.0.tar.gz -C ~/dompetme-app
chmod +x ~/dompetme-app/dompetme
~/dompetme-app/dompetme
~~~
*(Jika gagal terbuka di Ubuntu/Linux Mint/Debian, jalankan `sudo apt install -y libgtk-3-0 libsqlite3-0`).*

---

## Komunitas, Keamanan & Lisensi

- **[License (MIT)](LICENSE)**
- **[Code of Conduct](CODE_OF_CONDUCT.md)**
- **[Contributing](CONTRIBUTING.md)**
- **[Security Policy](SECURITY.md)**
- **[Accessibility](ACCESSIBILITY.md)**

---

## Pengembang & Tautan

- **Developer**: `@zuperdinzzz`
- **Website**: [dompetme-web.vercel.app](https://dompetme-web.vercel.app/)
- **Bio-in-Link**: [zuperdinzzz-blue.vercel.app/html](https://zuperdinzzz-blue.vercel.app/html/)
- **Repository**: [github.com/zuperdinzzz/dompetme](https://github.com/zuperdinzzz/dompetme)
- **Terinspirasi dari**: [ilramdhan/dompetku](https://github.com/ilramdhan/dompetku)
