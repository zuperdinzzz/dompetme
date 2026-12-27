# Security Policy

Protecting the security and privacy of user financial data is a top priority for **DompetMe**.

## Supported Versions

| Version | Security Support |
|---|---|
| `1.4.x` (latest) | Supported |
| `< 1.4.0` | Unsupported (please upgrade) |

## Reporting a Vulnerability

**Please do not open a public Issue** to report security vulnerabilities.

Report privately via **GitHub Security Advisories**:
- [Submit a Private Vulnerability Report](https://github.com/zuperdinzzz/dompetme/security/advisories/new)

Please include:
1. A clear description of the vulnerability and its potential impact.
2. Steps to reproduce the issue.
3. Affected platform and version (Android / Linux / Windows).

## Security Best Practices
- **Local-First Storage**: All records stay locally on the user's device without third-party cloud servers.
- **Unique Self-Host Token**: Each device generates a unique random token for self-host sync. Regenerate it anytime if you suspect exposure.
- **Use Private Networks for Remote Sync**: Prefer encrypted private networks such as **Tailscale** or **ZeroTier** rather than exposing plain HTTP directly to the public internet.
- **App Lock**: Enable **Fingerprint / Biometric Lock** and/or a **4–6 digit PIN** in *Settings → Security*.
- **Credentials & Keystores**: Never commit signing keystores or OAuth client secrets to public repositories.
