<div align="center">
  <img src="assets/icon.png" alt="DompetMe Logo" width="96" height="96" />
  <h1>DompetMe</h1>
  <p><strong>🇺🇸 English</strong> • <a href="README.id.md">🇮🇩 Bahasa Indonesia</a></p>
  <p><strong>Local-First &amp; Self-Hosted Personal Finance App</strong></p>
  <p>Runs natively on <strong>Android</strong>, <strong>Linux</strong>, and <strong>Windows</strong> with private local storage — no third-party cloud required.</p>
  <p>
    <a href="https://dompetme-web.vercel.app/"><strong>Website</strong></a> •
    <a href="https://github.com/zuperdinzzz/dompetme/releases"><strong>Download (v1.4.4)</strong></a> •
    <a href="https://zuperdinzzz-blue.vercel.app/html/"><strong>Bio-in-Link</strong></a> •
    <a href="https://github.com/zuperdinzzz/dompetme"><strong>GitHub</strong></a>
  </p>
</div>

---

## About DompetMe

**DompetMe** is a free, open-source personal finance tracker that keeps all data directly on your own devices. On **Android**, it can act as a local host over Wi-Fi or a private VPN (**Tailscale**), allowing your **Linux & Windows** desktop apps to sync two-way directly with your phone.

---

## Key Features

### 1. Money Tracking & Assets
- **3 Quick Action Buttons**: Large, beginner-friendly buttons (**Expense**, **Income**, **Transfer**) on the Home screen.
- **Quick Entry**: Type naturally like `"coffee 25k"` or `"salary 8m"` to auto-detect amount, type, and category.
- **Multi-Wallet & Transfers**: Manage Cash, Bank Accounts, E-Wallets, and Cards with transfer fees.
- **Budget Pockets**: Split wallets into monthly spending envelopes with low-balance alerts.
- **Monthly Budgets & Savings Goals**: Track category limits and step-by-step savings progress.
- **Gold Tracker**: Track weight (grams), buy price, and market price automatically included in **Net Worth**.
- **Debts, Installments & Receivables**: Record loans and partial repayments until paid off.
- **Recurring Transactions**: Schedule regular income or bills to auto-post when due.
- **Search, Filter & Export**: Keyword search, **CSV Export**, and **JSON Backup & Restore**.

### 2. Security & Privacy
- **Fingerprint / Biometric Lock**: Supports Android biometrics & Windows Hello with auto-lock on resume.
- **Security PIN (4–6 Digits)**: Works as fallback and desktop lock screen.
- **Privacy Mode**: One-tap button to mask all balances.
- **Google Account & Local Profile**: Sign in with Google or stay 100% offline with a local profile.
- **Unique Auto-Generated Token**: Every device creates its own random self-host token that can be regenerated anytime.

### 3. Experience & Languages
- **Minimalist & Responsive**: Clean layout with **Dark/Light mode** persisted across restarts.
- **10 Languages & Auto Currency**: Supports Indonesian, English, Malay, Arabic *(auto RTL)*, Chinese, Japanese, Korean, Spanish, French, and German — currency formatting and default categories update automatically with your chosen language.
- **Auto Update Notifier**: Checks GitHub Releases and notifies you when a newer version is available.

---

## Supported Languages

All 10 languages can be switched anytime from the globe icon (`🌐`) or **Settings → Language**. Currency formatting and default categories update automatically with built-in vector flags.

| Flag | Language | Code | Currency | Notes |
|:---:|---|:---:|:---:|---|
| 🇺🇸 | English | `en` | `$` | Default |
| 🇮🇩 | Bahasa Indonesia | `id` | `Rp` | — |
| 🇲🇾 | Bahasa Melayu | `ms` | `RM` | — |
| 🇸🇦 | العربية (Arabic) | `ar` | `SAR` | Auto RTL layout |
| 🇨🇳 | 中文 (Chinese) | `zh` | `¥` | — |
| 🇯🇵 | 日本語 (Japanese) | `ja` | `¥` | — |
| 🇰🇷 | 한국어 (Korean) | `ko` | `₩` | — |
| 🇪🇸 | Español (Spanish) | `es` | `€` | — |
| 🇫🇷 | Français (French) | `fr` | `€` | — |
| 🇩🇪 | Deutsch (German) | `de` | `€` | — |

---

## Self-Host Sync Guide

1. Ensure your **Android** phone and **Linux / Windows** PC are on the same **Wi-Fi** or connected via **Tailscale**.
2. On **DompetMe Android**: open **Settings** → enable **Self-Host Server (Android)** → note the **Host Address** and **Unique Token** displayed on screen.
3. On **DompetMe Desktop (Linux / Windows)**: open **Settings** → under **Sync with Android Host**, enter that **Host Address** and **Token** → click **Sync 2-Way Now**.

---

## Installation

Download the latest release from **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)**.

### 1. Android (`.apk`)
1. Open **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)** on your Android browser.
2. Download **`dompetme-android-v1.4.4.apk`**.
3. Tap the APK → allow **Install from unknown sources** if prompted → tap **Install**.

> **Tip:** If updating fails due to signature change, export a **JSON Backup** (or sync to Desktop) first, then uninstall the old version before installing the new one.

### 2. Windows (`.exe`)
1. Download **`dompetme-windows-x64-v1.4.4.zip`**.
2. **Extract the entire ZIP** into one folder (keep `dompetme.exe` together with all `.dll` files and `data/`).
3. Run **`dompetme.exe`** (if SmartScreen appears, click **More info → Run anyway**).

### 3. Linux (x86_64)
~~~bash
mkdir -p ~/dompetme-app
tar -xzf dompetme-linux-x64-v1.4.4.tar.gz -C ~/dompetme-app
chmod +x ~/dompetme-app/dompetme
~/dompetme-app/dompetme
~~~
*(If the app fails to open on Ubuntu/Mint/Debian, install `sudo apt install -y libgtk-3-0 libsqlite3-0`).*

---

## Community, Security & License

- **[License (MIT)](LICENSE)**
- **[Code of Conduct](CODE_OF_CONDUCT.md)**
- **[Contributing](CONTRIBUTING.md)**
- **[Security Policy](SECURITY.md)**
- **[Accessibility](ACCESSIBILITY.md)**

---

## Developer & Links

- **Developer**: `@zuperdinzzz`
- **Website**: [dompetme-web.vercel.app](https://dompetme-web.vercel.app/)
- **Bio-in-Link**: [zuperdinzzz-blue.vercel.app/html](https://zuperdinzzz-blue.vercel.app/html/)
- **Repository**: [github.com/zuperdinzzz/dompetme](https://github.com/zuperdinzzz/dompetme)
- **Inspired by**: [ilramdhan/dompetku](https://github.com/ilramdhan/dompetku)
