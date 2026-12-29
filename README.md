<div align="center">
  <img src="assets/icon.png" alt="DompetMe Logo" width="96" height="96" />
  <h1>DompetMe</h1>
  <p><strong>🇺🇸 English</strong> • <a href="README.id.md">🇮🇩 Bahasa Indonesia</a></p>
  <p><strong>Local-First &amp; Self-Hosted Personal Finance App</strong></p>
  <p>Runs natively on <strong>Android</strong>, <strong>Linux</strong>, and <strong>Windows</strong> with private local storage — no third-party cloud required.</p>
  <p>
    <a href="https://dompetme-web.vercel.app/"><strong>Website</strong></a> •
    <a href="https://github.com/zuperdinzzz/dompetme/releases"><strong>Download (v1.5.0)</strong></a> •
    <a href="https://zuperdinzzz-blue.vercel.app/html/"><strong>Bio-in-Link</strong></a> •
    <a href="https://github.com/zuperdinzzz/dompetme"><strong>GitHub</strong></a>
  </p>
</div>

---

## About DompetMe

**DompetMe** is a free, open-source personal finance tracker that keeps all data directly on your own devices. On **Android**, it can act as a local host over Wi-Fi or a private VPN (**Tailscale**), allowing your **Linux & Windows** desktop apps to sync two-way directly with your phone.

---

## Key Features

### 1. Money Tracking, Wallets & Assets
- **Clean 5-Tab Navigation**: **Home**, **History**, **Analytics**, **Assets** *(wallet icon)*, and **Settings** — with a quick **Add (`+`)** button right in the top bar next to the Dark Mode toggle.
- **Quick Actions & Quick Entry**: 3 large Home buttons (**Expense**, **Income**, **Transfer**) plus natural text input like `"coffee 25k"` or `"salary 8m"`.
- **Custom Wallet Colors**: Pick your own color for each wallet; wallet colors are reflected across Home cards, Transactions, Assets, Settings, and Reports.
- **Full Edit & Delete Support**: Tap any transaction, wallet, pocket, budget, savings goal, gold holding, debt/receivable, or recurring rule to edit or delete it anytime.
- **Pockets, Goals & Gold Tracker**: Monthly spending envelopes with low-balance alerts, savings goals with progress bars, and gold holdings (grams, buy price, market price) included in **Net Worth**.
- **Debts, Receivables & Recurring Rules**: Track partial repayments until paid off and schedule recurring income or bills automatically.
- **Search, Filter & Export**: Keyword search, type filters, **CSV Export**, and **JSON Backup & Restore**.

### 2. Analytics & PDF Reports
- **Analytics Submenu**: Interactive **Month/Year picker**, **Monthly / Yearly** toggle, KPI summary (Income, Expense, Net Cashflow, Savings Rate), cashflow bar chart, category donut chart, and Top 5 largest expenses.
- **Report Submenu**: Executive summary, wallet summary (color-coded), full period transaction list, and **Print / Export PDF** directly from Android, Linux, and Windows.

### 3. Security, Privacy & Design
- **Modern Typography**: **Plus Jakarta Sans** for clean UI readability paired with **JetBrains Mono** dotted-zero (`0`) figures for numbers.
- **Fingerprint & PIN Lock**: Android biometric / Windows Hello lock with auto-lock on resume, plus a 4–6 digit PIN fallback.
- **Privacy Mode**: One-tap button to mask all balances.
- **Google Account & Local Profile**: Sign in with Google or stay 100% offline with a local profile.
- **Unique Self-Host Token**: Each device automatically generates a random security token that can be regenerated anytime.
- **Persistent Dark/Light Mode**: Remembers your theme across app restarts.
- **In-App Update Notifier**: Automatically alerts you when a new version is published on GitHub Releases.

---

## Supported Languages

All 10 languages can be switched anytime from **Settings → Language**. Currency formatting and default categories update automatically with built-in cross-platform vector flags.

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
*Android 6.0+*

1. Open **[GitHub Releases](https://github.com/zuperdinzzz/dompetme/releases)** on your Android browser.
2. Download **`dompetme-android-v1.5.0.apk`**.
3. Tap the APK → allow **Install from unknown sources** if prompted → tap **Install**.

> **Tip:** Future updates install smoothly in place without deleting your data. If updating from a very old build with a different signature, export a **JSON Backup** (or sync to Desktop) first before reinstalling once.

### 2. Windows (`.exe`)
*Windows 10 / 11 (64-bit)*

1. Download **`dompetme-windows-x64-v1.5.0.zip`**.
2. **Extract the entire ZIP** into one folder (keep `dompetme.exe` together with all `.dll` files and `data/`).
3. Run **`dompetme.exe`** *(if SmartScreen appears, click **More info → Run anyway**)*.

### 3. Linux (x86_64)
~~~bash
mkdir -p ~/dompetme-app
tar -xzf dompetme-linux-x64-v1.5.0.tar.gz -C ~/dompetme-app
chmod +x ~/dompetme-app/dompetme
~/dompetme-app/dompetme
~~~
*(If the app fails to open on Ubuntu/Linux Mint/Debian, install `sudo apt install -y libgtk-3-0 libsqlite3-0`).*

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
