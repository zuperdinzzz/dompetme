<div align="center">
  <img src="assets/icon.png" alt="DompetMe Logo" width="96" height="96" />
  <h1>DompetMe</h1>
  <p><strong>Aplikasi Manajemen Keuangan Pribadi Local-First &amp; Self-Hosted</strong></p>
  <p>Berjalan native di <strong>Android</strong>, <strong>Linux</strong>, dan <strong>Windows</strong> dengan database SQLite pribadi — tanpa VPS, tanpa cloud pihak ketiga.</p>
  <p>
    <a href="https://github.com/zuperdinzzz/dompetme/releases"><strong>Download Rilis (v1.4.0)</strong></a> •
    <a href="https://zuperdinzzz-blue.vercel.app/html/"><strong>Bio-in-Link / Website</strong></a> •
    <a href="https://github.com/zuperdinzzz/dompetme"><strong>GitHub</strong></a>
  </p>
</div>

---

## Tentang DompetMe

**DompetMe** dibangun dengan **Flutter + SQLite** agar data keuangan Anda 100% tersimpan di perangkat Anda sendiri. Pada **Android**, aplikasi ini dapat berfungsi langsung sebagai **Self-Hosted Database Server** di jaringan Wi-Fi lokal atau **Tailscale**, sehingga aplikasi desktop (**Linux & Windows**) dapat melakukan sinkronisasi dua arah langsung ke HP Anda.

---

## Fitur Lengkap

### 1. Pencatatan Keuangan & Aset
- **3 Tombol Aksi Cepat di Beranda**: Tombol besar dan jelas (**Keluar**, **Masuk**, **Transfer**) yang ramah digunakan oleh semua kalangan.
- **Catat Cepat (Quick Entry)**: Ketik singkat seperti `"kopi 25rb"` atau `"gaji 8jt"` → nominal, tipe transaksi, dan kategori langsung terdeteksi otomatis.
- **Multi-Dompet & Transfer**: Kelola Tunai, Rekening Bank, E-Wallet, dan Kartu lengkap dengan transfer antar dompet serta biaya admin.
- **Kantong (Pockets)**: Pembagian pos anggaran bulanan di dalam dompet dengan peringatan otomatis ketika saldo kantong menipis.
- **Anggaran Kategori Bulanan**: Pantau persentase pemakaian dengan indikator warna (Aman / 80%+ Hampir Habis / Melebihi Batas) dan batas yang bisa diubah kapan saja.
- **Target Tabungan (Goals)**: Catat tujuan tabungan dengan progress bar dan tombol setor bertahap.
- **Tabungan Emas (Gold Tracker)**: Catat berat (gram), harga beli, dan update harga pasar untuk memantau nilai aset serta untung/rugi (otomatis masuk ke **Net Worth**).
- **Utang, Cicilan & Piutang**: Catat pinjaman maupun uang yang dipinjam orang lain, mendukung pembayaran bertahap hingga status **Lunas**.
- **Transaksi Berulang (Recurring)**: Jadwalkan gaji, tagihan internet, atau langganan dengan interval hari tertentu agar tercatat otomatis saat jatuh tempo.
- **Pencarian, Filter & Ekspor**: Cari transaksi, filter per tipe, **Ekspor CSV** (untuk Excel / LibreOffice Calc), serta **Backup & Restore JSON**.

### 2. Keamanan, Privasi & Akun
- **Kunci Sidik Jari (Biometrik)**: Mendukung sensor sidik jari Android & Windows Hello (`local_auth`) lengkap dengan *auto-lock* saat aplikasi kembali dari background.
- **PIN Keamanan (4–6 Digit)**: Berfungsi sebagai cadangan biometrik sekaligus kunci layar untuk pengguna Desktop.
- **Mode Privasi**: Ikon mata di AppBar untuk menyembunyikan seluruh nominal saldo (`Rp ••••••`).
- **Akun Google & Akun Lokal**: Mendukung login **Akun Google** (native di Android & OAuth 2.0 PKCE via browser di Linux/Windows) atau **Akun Lokal** offline.
- **Token Self-Host Unik Otomatis**: Setiap perangkat otomatis membuat token acak unik (contoh: `dm-7k9p2x4m8q`) dan dilengkapi tombol acak ulang (*regenerate*).

### 3. Pengalaman Pengguna (UI/UX)
- **Tampilan Minimalis & Responsif**: Layout bersih dan lega, warna solid kontras tinggi (tanpa gradient banding), navigasi bawah di Android (*NavigationBar*), dan sidebar terpusat di Desktop (*NavigationRail*).
- **Mode Gelap & Terang**: Ikuti sistem atau ganti langsung dari ikon di AppBar.
- **Multi-Bahasa (10 Bahasa)**: Ganti bahasa kapan saja lewat ikon Bola Dunia (`🌐`) di pojok kanan atas atau di menu Pengaturan:
  - 🇮🇩 Bahasa Indonesia • 🇺🇸 English • 🇲🇾 Bahasa Melayu • 🇸🇦 العربية *(otomatis RTL)* • 🇨🇳 中文 • 🇯🇵 日本語 • 🇰🇷 한국어 • 🇪🇸 Español • 🇫🇷 Français • 🇩🇪 Deutsch
- **Tentang Aplikasi (About)**: Menampilkan versi aplikasi serta tautan **GitHub Proyek** dan **Bio-in-Link** yang langsung membuka browser di Android, Linux, dan Windows.

---

## Arsitektur Self-Host & Endpoint API

Setiap perangkat menyimpan database lokal **`dompetme.db`** menggunakan SQLite (`sqflite` di Android, `sqflite_common_ffi` di Linux/Windows). Saldo dompet dihitung secara dinamis dari saldo awal ditambah riwayat transaksi sehingga akurat dan bebas selisih saat sinkronisasi.

Saat **Self-Host Server** diaktifkan (default port `8088`), aplikasi menyediakan endpoint berikut:

| Method | Endpoint | Fungsi |
|---|---|---|
| `GET` | `/` | Web Dashboard mini di browser (ringkasan Net Worth & 25 transaksi terbaru) |
| `GET` | `/api/ping` | Cek status server |
| `GET` | `/api/sync` | Ambil seluruh data JSON *(wajib header `x-dompetme-token`)* |
| `POST` | `/api/sync` | Sinkronisasi 2-arah berbasis **UUID & Last-Write-Wins** *(wajib header `x-dompetme-token`)* |
| `POST` | `/api/quick` | Tambah transaksi cepat lewat JSON `{"text": "kopi 25rb"}` *(wajib header `x-dompetme-token`)* |

---

## Cara Menggunakan Self-Host & Sinkronisasi

1. Pastikan HP Android dan PC (Linux/Windows) berada di **Wi-Fi yang sama** atau terhubung lewat **Tailscale** (untuk sinkronisasi dari luar rumah tanpa sewa VPS).
2. Di **DompetMe Android**: buka tab **Pengaturan** → aktifkan **Self-Host Server (Android)** → catat **Alamat Host** (mis. `192.168.6.15:8088` atau IP Tailscale) dan **Token Unik** (mis. `dm-xxxxxxxxxx`).
3. Di **DompetMe Desktop (Linux/Windows)**: buka tab **Pengaturan** → pada bagian **Sinkronisasi ke Host Android**, masukkan **IP:Port** dan **Token dari HP Android** → klik **Sync 2-Arah Sekarang**.
4. IP dan Token tujuan akan tersimpan otomatis di Desktop untuk sinkronisasi berikutnya.

---

## Instalasi & Build

Unduh file rilis terbaru di halaman **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)**.

### 1. Android (`.apk`)
*Package ID: `id.my.dompetme` (Android 6.0+)*

**Cara Langsung di HP (Paling Mudah):**
1. Buka **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)** di browser HP Android.
2. Unduh file **`dompetme-android-v1.4.0.apk`**.
3. Ketuk file APK yang selesai diunduh → izinkan **Install aplikasi dari sumber tidak dikenal** jika diminta → ketuk **Install**.

**Cara via ADB (USB atau Wireless Debugging):**
~~~bash
# Hubungkan perangkat (jika memakai Wireless Debugging)
adb connect <IP_HP>:<PORT>

# Install APK
adb install -r dompetme-android-v1.4.0.apk
~~~

**Catatan Update & Troubleshooting Android:**
- Jika muncul **`INSTALL_FAILED_UPDATE_INCOMPATIBLE`**: lakukan **Backup JSON** (atau **Sync** ke Desktop) terlebih dahulu, lalu uninstall versi lama (`adb uninstall id.my.dompetme`) sebelum menginstall versi baru.
- Pada HP **Xiaomi / Redmi / POCO (MIUI/HyperOS)** jika muncul **`INSTALL_FAILED_USER_RESTRICTED`**: nyalakan layar HP, aktifkan **Pasang melalui USB (Install via USB)** di *Opsi developer*, lalu tap **Izinkan / Install** saat popup muncul.

---

### 2. Windows (`.exe`)
*Windows 10 / 11 (64-bit)*

1. Unduh file **`dompetme-windows-x64-v1.4.0.zip`** dari **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)**.
2. **Ekstrak seluruh isi ZIP** ke satu folder (mis. `C:\Program Files\DompetMe` atau `Documents\DompetMe`).
   > **Penting:** Jangan hanya menyalin file `dompetme.exe` sendirian — semua file `.dll` dan folder `data/` di dalamnya wajib berada di folder yang sama.
3. Jalankan **`dompetme.exe`**.
   - Jika muncul peringatan **Windows Defender SmartScreen** (*Windows protected your PC*), klik **More info** → **Run anyway**.
4. *(Opsional)* Klik kanan `dompetme.exe` → **Send to → Desktop (create shortcut)** atau **Pin to Taskbar** agar mudah dibuka kapan saja.

---

### 3. Linux (Linux Mint / Ubuntu / Debian / Arch / Fedora)
*Linux x86_64*

**Cara Menjalankan Cepat:**
1. Unduh **`dompetme-linux-x64-v1.4.0.tar.gz`** dari **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)**.
2. Ekstrak dan jalankan:
~~~bash
mkdir -p ~/dompetme-app
tar -xzf dompetme-linux-x64-v1.4.0.tar.gz -C ~/dompetme-app
chmod +x ~/dompetme-app/dompetme
~/dompetme-app/dompetme
~~~

**Cara Memasang Permanen ke Menu Desktop (Linux Mint / Ubuntu):**
~~~bash
mkdir -p ~/.local/share/dompetme-app ~/.local/share/applications ~/.local/bin
tar -xzf dompetme-linux-x64-v1.4.0.tar.gz -C ~/.local/share/dompetme-app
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
Setelah selesai, buka **Menu Aplikasi → ketik `DompetMe`** (atau jalankan `dompetme` dari terminal).

**Dependensi Runtime Linux (jika aplikasi gagal terbuka):**
~~~bash
# Ubuntu / Linux Mint / Debian
sudo apt update && sudo apt install -y libgtk-3-0 libsqlite3-0
~~~

**Cara Uninstall dari Linux:**
~~~bash
rm -rf ~/.local/share/dompetme-app ~/.local/share/applications/dompetme.desktop ~/.local/bin/dompetme
~~~

---

### 4. Perangkat Lain (macOS / iOS / Chromebook / Browser)
- **Web Dashboard Mini (Semua Perangkat)**: Saat **Self-Host Server** di aplikasi Android aktif, buka browser di perangkat mana saja yang berada di jaringan Wi-Fi / Tailscale yang sama ke **`http://<IP-ANDROID>:8088`** untuk melihat ringkasan *Net Worth* dan 25 transaksi terbaru.
- **macOS (Build Sendiri di Mac)**:
~~~bash
flutter pub get
flutter build macos --release
~~~

---

### 5. Build Manual dari Source & GitHub Actions
~~~bash
git clone https://github.com/zuperdinzzz/dompetme.git
cd dompetme
flutter pub get

flutter build apk --release      # Android
flutter build linux --release    # Linux (butuh clang, cmake, ninja-build, libgtk-3-dev, libsqlite3-dev)
flutter build windows --release  # Windows (Visual Studio C++ workload)
~~~

Setiap `push` ke branch `main` otomatis mem-build **APK Android**, **Linux x64**, dan **Windows x64** melalui `.github/workflows/build.yml`. Jika ingin menanamkan Google OAuth Client ID saat build CI, tambahkan GitHub Secrets berikut:
- `GOOGLE_WEB_CLIENT_ID` *(Web Client ID untuk Android)*
- `GOOGLE_DESKTOP_CLIENT_ID` *(Desktop Client ID untuk Linux & Windows)*
- `GOOGLE_DESKTOP_CLIENT_SECRET` *(Desktop Client Secret untuk Linux & Windows)*

---

## Struktur Proyek

~~~text
lib/
├── main.dart                     # Entry point, tema minimalis, Beranda, Transaksi & Sheet Catat
├── models/
│   └── finance_models.dart       # Model UUID (Wallet, Pocket, Category, Transaction, Goal, Debt, Gold, Recurring)
├── database/
│   └── db_helper.dart            # SQLite v3, kalkulasi saldo, recurring auto-post, sync merge & token unik
├── services/
│   ├── auth_service.dart         # Fingerprint/Biometrik (local_auth), PIN, Google Sign-In & Desktop OAuth PKCE
│   ├── self_host_server.dart     # Embedded HTTP Server (shelf) & Web Dashboard mini
│   └── sync_client.dart          # Client sinkronisasi 2-arah ke Host Android
├── pages/
│   ├── assets_page.dart          # Sub-tab Anggaran, Kantong, Target, Emas, Utang & Rutin
│   ├── lock_screen.dart          # Layar kunci Sidik Jari & keypad PIN
│   └── settings_page.dart        # Bahasa, Akun, Keamanan, Dompet, Self-Host, Sync, Backup/Restore & About
└── utils/
    ├── app_strings.dart          # Kamus 10 bahasa & dialog pemilih bahasa
    └── quick_parser.dart         # Parser input cepat ("kopi 25rb", "gaji 8jt")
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
