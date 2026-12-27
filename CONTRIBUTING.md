# Contributing to DompetMe

Thank you for considering contributing to **DompetMe**! Contributions of all kinds are welcome — bug reports, feature ideas, translations, UI/UX improvements, documentation, and pull requests.

## How to Contribute

1. **Report a Bug or Request a Feature**
   - Open an issue on [GitHub Issues](https://github.com/zuperdinzzz/dompetme/issues) and include reproduction steps, your platform (Android, Linux, or Windows), and app version.

2. **Fork & Set Up Locally**
~~~bash
git clone https://github.com/YOUR_USERNAME/dompetme.git
cd dompetme
flutter pub get
~~~

3. **Create a Feature Branch**
~~~bash
git checkout -b feat/short-feature-name
~~~

4. **Check Your Code Before Committing**
~~~bash
flutter analyze --no-fatal-infos
flutter build linux --release   # optional on Linux
~~~

5. **Submit a Pull Request**
   - Ensure no sensitive files (keystores, tokens, or OAuth secrets) are committed.
   - Briefly describe what changed in your Pull Request.

## Great Areas to Contribute
- **Translations**: Add or refine strings in `lib/utils/app_strings.dart`.
- **UI/UX & Accessibility**: Improve contrast, screen reader labels, and keyboard navigation on desktop.
- **Finance Features**: Charts, custom categories, or smarter quick-entry parsing in `lib/utils/quick_parser.dart`.
- **Documentation**: Installation tips or self-host guides.

## Contribution License
By contributing to this repository, you agree that your contributions will be licensed under the [MIT License](LICENSE).
