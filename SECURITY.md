# Security Policy

Keamanan dan privasi data keuangan pengguna adalah prioritas utama **DompetMe**.

## Versi yang Didukung

| Versi | Status Dukungan Keamanan |
|---|---|
| `1.4.x` (terbaru) | Didukung |
| `< 1.4.0` | Tidak didukung (harap perbarui ke rilis terbaru) |

## Melaporkan Celah Keamanan

**Mohon jangan membuka Issue publik** untuk melaporkan kerentanan keamanan.

Laporkan secara privat melalui fitur **GitHub Security Advisories**:
- [Laporkan Kerentanan Privat](https://github.com/zuperdinzzz/dompetme/security/advisories/new)

Sertakan detail berikut dalam laporan:
1. Deskripsi kerentanan dan potensi dampaknya.
2. Langkah untuk mereproduksi masalah.
3. Platform & versi aplikasi (Android / Linux / Windows).

## Praktik Keamanan DompetMe
- **Local-First Database**: Seluruh data transaksi disimpan lokal di `dompetme.db` pada perangkat pengguna, tanpa dikirim ke server pihak ketiga.
- **Token Acak Unik Self-Host**: Setiap perangkat menghasilkan token acak unik otomatis (`dm-xxxxxxxxxx`) untuk autentikasi header `x-dompetme-token` pada endpoint `/api/sync` dan `/api/quick`. Gunakan tombol acak ulang jika token diduga bocor.
- **Jangan Expose Port `8088` Langsung ke Internet Publik**: Untuk sinkronisasi jarak jauh antar jaringan, gunakan jaringan privat terenkripsi seperti **Tailscale** atau **ZeroTier**, bukan port forwarding HTTP polos di router.
- **Kunci Aplikasi**: Aktifkan **Kunci Sidik Jari (Biometrik)** dan/atau **PIN 4–6 digit** di menu *Pengaturan → Keamanan*.
- **Kredensial & Keystore**: Jangan pernah menyimpan file keystore (`.jks`) atau OAuth Client Secret di dalam repository publik; gunakan **GitHub Secrets** pada CI/CD.
