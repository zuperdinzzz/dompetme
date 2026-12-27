<div align="center">
  <img src="assets/icon.png" alt="DompetMe Logo" width="96" height="96" />
  <h1>DompetMe</h1>
  <p><a href="README.md">🇺🇸 English</a> • <strong>🇮🇩 Bahasa Indonesia</strong></p>
  
  <p><strong>Aplikasi Manajemen Keuangan Pribadi Local-First &amp; Self-Hosted</strong></p>
  <p>Tersedia untuk <strong>Android</strong>, <strong>Linux</strong>, dan <strong>Windows</strong> dengan penyimpanan lokal pribadi — tanpa cloud pihak ketiga.</p>
  <p>
    <a href="https://github.com/zuperdinzzz/dompetme/releases"><strong>Download Rilis (v1.4.4)</strong></a> •
    <a href="https://dompetme-web.vercel.app/"><strong>Website</strong></a> •
    <a href="https://zuperdinzzz-blue.vercel.app/html/"><strong>Bio-in-Link</strong></a> •
    <a href="https://github.com/zuperdinzzz/dompetme"><strong>GitHub</strong></a>
  </p>
</div>

---

## Tentang DompetMe

**DompetMe** adalah aplikasi pencatat keuangan pribadi yang menyimpan seluruh data langsung di perangkat Anda. Pada **Android**, aplikasi ini dapat berperan sebagai host lokal di jaringan Wi-Fi atau VPN privat (**Tailscale**), sehingga aplikasi desktop (**Linux & Windows**) dapat melakukan sinkronisasi dua arah langsung ke HP Anda.

---

## Fitur Utama

### 1. Pencatatan Keuangan & Aset
- **3 Tombol Aksi Cepat**: Tombol besar dan jelas (**Keluar**, **Masuk**, **Transfer**) yang ramah untuk semua kalangan.
- **Catat Cepat**: Ketik singkat seperti `"kopi 25rb"` atau `"gaji 8jt"` untuk otomatis mendeteksi nominal, jenis transaksi, dan kategori.
- **Multi-Dompet & Transfer**: Kelola Tunai, Bank, E-Wallet, dan Kartu lengkap dengan biaya admin transfer.
- **Kantong (Pockets)**: Pembagian pos anggaran bulanan di dalam dompet dengan peringatan saldo menipis.
- **Anggaran & Target Tabungan**: Pantau batas pengeluaran bulanan dan progres tabungan secara bertahap.
- **Tabungan Emas**: Catat berat (gram), harga beli, dan harga pasar yang otomatis masuk ke **Net Worth**.
- **Utang, Cicilan & Piutang**: Catat pinjaman dan pembayaran bertahap hingga lunas.
- **Transaksi Berulang**: Jadwalkan pemasukan/pengeluaran rutin agar tercatat otomatis saat jatuh tempo.
- **Pencarian, Filter & Ekspor**: Cari riwayat, **Ekspor CSV**, serta **Backup & Restore JSON**.

### 2. Keamanan & Privasi
- **Kunci Sidik Jari (Biometrik)**: Mendukung sensor sidik jari Android & Windows Hello dengan *auto-lock* saat aplikasi kembali dari background.
- **PIN Keamanan (4–6 Digit)**: Cadangan biometrik dan kunci layar untuk desktop.
- **Mode Privasi**: Sembunyikan seluruh nominal saldo (`Rp ••••••`) dengan satu ketukan.
- **Akun Google & Akun Lokal**: Pilih masuk dengan akun Google atau profil lokal offline.
- **Token Unik Otomatis**: Setiap perangkat menghasilkan token keamanan acak berbeda yang dapat diacak ulang kapan saja.

### 3. Tampilan & Bahasa
- **Minimalis & Responsif**: Layout bersih dan lega, nyaman di layar HP maupun desktop, dengan **Mode Gelap & Terang**.
- **10 Bahasa**: Indonesia, English, Melayu, العربية *(RTL otomatis)*, 中文, 日本語, 한국어, Español, Français, dan Deutsch — dapat diganti kapan saja lewat ikon bola dunia (`🌐`).
- **Notifikasi Pembaruan Otomatis**: Otomatis mengecek & memunculkan notifikasi jika ada rilis versi baru di GitHub.
- **Tentang Aplikasi**: Tautan langsung ke **GitHub Proyek** dan **Bio-in-Link**.

---

## Bahasa yang Didukung

Ke-10 bahasa dapat diganti kapan saja melalui ikon bola dunia (`🌐`) atau menu **Pengaturan → Bahasa**. Format mata uang dan nama kategori bawaan otomatis berubah mengikuti bahasa pilihan dengan ikon bendera vektor bawaan.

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
2. Di **DompetMe Android**: buka tab **Pengaturan** → aktifkan **Self-Host Server (Android)** → catat **Alamat Host** dan **Token Unik** yang tampil di layar.
3. Di **DompetMe Desktop (Linux / Windows)**: buka tab **Pengaturan** → pada bagian **Sinkronisasi ke Host Android**, masukkan **Alamat Host** dan **Token** tersebut → klik **Sync 2-Arah Sekarang**.

---

## Instalasi

Unduh file rilis terbaru di halaman **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)**.

### 1. Android (`.apk`)
*Android 6.0 ke atas*

1. Buka **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)** di browser HP Android.
2. Unduh file **`dompetme-android-v1.4.4.apk`**.
3. Ketuk file APK → izinkan **Install dari sumber tidak dikenal** jika diminta → ketuk **Install**.

> **Tips:** Jika gagal menimpa versi lama saat update, lakukan **Backup JSON** (atau **Sync** ke Desktop) terlebih dahulu, lalu uninstall versi lama sebelum memasang versi baru.

---

### 2. Windows (`.exe`)
*Windows 10 / 11 (64-bit)*

1. Unduh file **`dompetme-windows-x64-v1.4.4.zip`** dari **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)**.
2. **Ekstrak seluruh isi ZIP** ke satu folder (jangan hanya menyalin `dompetme.exe` saja — semua file `.dll` dan folder `data/` harus tetap bersama di satu folder).
3. Jalankan **`dompetme.exe`**.
   - Jika muncul **Windows Defender SmartScreen**, klik **More info** → **Run anyway**.
4. *(Opsional)* Klik kanan `dompetme.exe` → **Send to → Desktop (create shortcut)** atau **Pin to Taskbar**.

---

### 3. Linux (Linux Mint / Ubuntu / Debian / Arch / Fedora)
*Linux x86_64*

**Menjalankan Langsung:**
~~~bash
mkdir -p ~/dompetme-app
tar -xzf dompetme-linux-x64-v1.4.4.tar.gz -C ~/dompetme-app
chmod +x ~/dompetme-app/dompetme
~/dompetme-app/dompetme
~~~

**Memasang ke Menu Desktop (Linux Mint / Ubuntu):**
~~~bash
mkdir -p ~/.local/share/dompetme-app ~/.local/share/applications ~/.local/bin
tar -xzf dompetme-linux-x64-v1.4.4.tar.gz -C ~/.local/share/dompetme-app
chmod +x ~/.local/share/dompetme-app/dompetme
ln -sf ~/.local/share/dompetme-app/dompetme ~/.local/bin/dompetme

cat << EOF_DESKTOP > ~/.local/share/applications/dompetme.desktop
[Desktop Entry]
Name=DompetMe
Comment=Manajemen Keuangan Pribadi Self-Hosted
Exec=$HOME/.local/share/dompetme-app/dompetme
Icon=$HOME/.local/share/dompetme-app/data/flutter_assets/assets/icon.png
Terminal=false
Type=Application
Categories=Office;Finance;Utility;
StartupWMClass=dompetme
EOF_DESKTOP

chmod +x ~/.local/share/applications/dompetme.desktop
update-desktop-database ~/.local/share/applications 2>/dev/null || true
~~~
Setelah itu, buka **Menu Aplikasi → ketik `DompetMe`**.

**Dependensi Runtime (jika aplikasi gagal terbuka di Linux):**
~~~bash
sudo apt update && sudo apt install -y libgtk-3-0 libsqlite3-0
~~~

**Uninstall dari Linux:**
~~~bash
rm -rf ~/.local/share/dompetme-app ~/.local/share/applications/dompetme.desktop ~/.local/bin/dompetme
~~~

---

## Pengembang & Tautan

- **Developer**: `@zuperdinzzz`
- **Bio-in-Link / Website**: [zuperdinzzz-blue.vercel.app/html](https://zuperdinzzz-blue.vercel.app)
- **Repository Proyek**: [github.com/zuperdinzzz/dompetme](https://github.com/zuperdinzzz/dompetme)
---

## Komunitas, Keamanan & Lisensi

- **[License (MIT)](LICENSE)** — Bebas digunakan, dimodifikasi, dan dibagikan sesuai ketentuan MIT License.
- **[Code of Conduct](CODE_OF_CONDUCT.md)** — Pedoman perilaku dan etika komunitas.
- **[Contributing](CONTRIBUTING.md)** — Panduan melaporkan bug, mengusulkan fitur, dan mengirim Pull Request.
- **[Security Policy](SECURITY.md)** — Kebijakan keamanan dan cara melaporkan celah keamanan secara privat.
- **[Accessibility](ACCESSIBILITY.md)** — Komitmen serta daftar fitur aksesibilitas di DompetMe.
