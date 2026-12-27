# DompetMe

**DompetMe** adalah aplikasi manajemen keuangan pribadi *local-first* & *self-hosted* berbasis Flutter + SQLite yang berjalan native di **Android**, **Linux**, dan **Windows**.

Jika dijalankan di **Android**, HP Anda dapat bertindak langsung sebagai **Self-Hosted Database Server** di jaringan Wi-Fi / Tailscale tanpa memerlukan VPS atau cloud eksternal.

---

## Fitur Utama

- **Catat Cepat (Quick Entry)**: Ketik langsung seperti `"kopi 25rb"` atau `"gaji 8jt"` untuk mencatat transaksi & memilih kategori otomatis.
- **Mode Privasi**: Ikon mata di AppBar untuk menyembunyikan seluruh nominal saldo (`Rp ••••••`).
- **Multi-Dompet & Transfer**: Kelola Tunai, Bank, E-Wallet, Kartu, serta transfer antar dompet lengkap dengan biaya admin.
- **Kantong (Pockets)**: Pembagian pos anggaran di dalam dompet dengan peringatan jika saldo menipis.
- **Anggaran Kategori & Target Tabungan (Goals)**: Pantau batas pengeluaran bulanan dan progres tabungan.
- **Tabungan Emas (Gold Tracker)**: Catat gram emas, harga beli, dan harga pasar untuk memantau profit/loss yang otomatis terhitung dalam **Net Worth**.
- **Utang, Cicilan & Piutang**: Catat tagihan/pinjaman dan pembayaran parsial hingga lunas.
- **Transaksi Berulang (Recurring)**: Jadwalkan gaji, tagihan internet, atau langganan agar tercatat otomatis saat jatuh tempo.
- **Ekspor CSV, Backup & Restore JSON**: Data Anda sepenuhnya milik Anda.
- **Self-Host Server di Android & Sync 2-Arah**:
  - Jalankan mini server HTTP (`port 8088`) langsung dari dalam aplikasi Android.
  - Dilengkapi **Web Dashboard mini** (`http://<IP-ANDROID>:8088`) dan endpoint `/api/quick` serta `/api/sync`.
  - Sinkronisasi 2-arah berbasis **UUID & Last-Write-Wins** antara Android dan Desktop (Linux/Windows).

---

## Cara Menggunakan Self-Host & Sinkronisasi

1. Pastikan HP Android dan PC (Linux/Windows) berada di **Wi-Fi yang sama** atau terhubung lewat **Tailscale**.
2. Di **DompetMe Android**: buka tab **Pengaturan** → nyalakan **Self-Host Server (Android)** → catat IP & Port yang tampil (mis. `192.168.6.15:8088`).
3. Di **DompetMe Desktop (Linux/Windows)**: buka tab **Pengaturan** → masukkan `IP:Port Host Android` dan **Token Unik** yang tampil di layar HP Android → klik **Sync 2-Arah Sekarang**.

---

## Instalasi & Build

Unduh installer siap pakai untuk **Android (`.apk`)**, **Linux**, dan **Windows (`.exe`)** pada halaman **[Releases](https://github.com/zuperdinzzz/dompetme/releases)**, atau build manual dari source:

~~~bash
flutter pub get
flutter build apk --release      # Android
flutter build linux --release    # Linux
flutter build windows --release  # Windows
~~~

---

## Pengembang & Kredit

- **Repository**: [github.com/zuperdinzzz/dompetme](https://github.com/zuperdinzzz/dompetme)
- **Developer**: `@zuperdinzzz`
- **Terinspirasi dari**: [ilramdhan/dompetku](https://github.com/ilramdhan/dompetku)
