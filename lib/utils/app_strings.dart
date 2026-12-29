import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'flag_icon.dart';

class LangInfo {
  final String code, flag, name, currencySymbol, locale;
  final int decimals;
  const LangInfo(this.code, this.flag, this.name, this.currencySymbol, this.locale, this.decimals);
}

class L10n {
  static const languages = [
    LangInfo('id', '🇮🇩', 'Bahasa Indonesia', 'Rp ', 'id_ID', 0),
    LangInfo('en', '🇺🇸', 'English', '\$', 'en_US', 2),
    LangInfo('ms', '🇲🇾', 'Bahasa Melayu', 'RM ', 'ms_MY', 2),
    LangInfo('ar', '🇸🇦', 'العربية', 'SAR ', 'ar', 2),
    LangInfo('zh', '🇨🇳', '中文', '¥', 'zh_CN', 2),
    LangInfo('ja', '🇯🇵', '日本語', '¥', 'ja_JP', 0),
    LangInfo('ko', '🇰🇷', '한국어', '₩', 'ko_KR', 0),
    LangInfo('es', '🇪🇸', 'Español', '€', 'es_ES', 2),
    LangInfo('fr', '🇫🇷', 'Français', '€', 'fr_FR', 2),
    LangInfo('de', '🇩🇪', 'Deutsch', '€', 'de_DE', 2),
  ];

  static LangInfo infoOf(String code) =>
      languages.where((l) => l.code == code).firstOrNull ?? languages.first;


  static const List<int> walletPalette = [
    0xFF0F766E, 0xFF10B981, 0xFF2563EB, 0xFF4F46E5, 0xFF7C3AED,
    0xFFEC4899, 0xFFEF4444, 0xFFF97316, 0xFFF59E0B, 0xFF475569,
  ];

  static TextStyle numStyle({double? size, FontWeight weight = FontWeight.bold, Color? color}) =>
      TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static String nameOf(String code) => infoOf(code).name;
  static String currencySymbol(String code) => infoOf(code).currencySymbol;
  static String maskedMoney(String code) => '${currencySymbol(code)}••••••';

  static String formatMoney(String code, double val) {
    final info = infoOf(code);
    final safeVal = val == 0 ? 0.0 : val;
    try {
      return NumberFormat.currency(locale: info.locale, symbol: info.currencySymbol, decimalDigits: info.decimals).format(safeVal);
    } catch (_) {
      return NumberFormat.currency(locale: 'en_US', symbol: info.currencySymbol, decimalDigits: info.decimals).format(safeVal);
    }
  }

  static String t(String lang, String key) =>
      _dict[lang]?[key] ?? _dict['en']?[key] ?? _dict['id']?[key] ?? key;

  static String translateCategory(String lang, String name) {
    const map = {
      'Gaji': 'cat_salary', 'Bonus': 'cat_bonus', 'Makan & Minum': 'cat_food',
      'Transportasi': 'cat_transport', 'Tagihan & Internet': 'cat_bills',
      'Belanja': 'cat_shopping', 'Hiburan': 'cat_entertainment',
    };
    final k = map[name];
    return k == null ? name : t(lang, k);
  }

  static String translatePocket(String lang, String name) {
    const map = {'Kebutuhan Harian': 'pk_daily', 'Dana Darurat': 'pk_emergency'};
    final k = map[name];
    return k == null ? name : t(lang, k);
  }

  static String translateWallet(String lang, String name) {
    const map = {'Dompet Tunai': 'wl_cash', 'Rekening Bank': 'wl_bank', 'E-Wallet': 'wl_ewallet'};
    final k = map[name];
    return k == null ? name : t(lang, k);
  }

  static String translateWalletType(String lang, String type) {
    const map = {'Tunai': 'wt_cash', 'Bank': 'wt_bank', 'E-Wallet': 'wt_ewallet', 'Kartu': 'wt_card'};
    final k = map[type];
    return k == null ? type : t(lang, k);
  }

  static Future<void> showPicker(BuildContext context, String current, ValueChanged<String> onSelect) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(current, 'choose_language')),
        content: SizedBox(
          width: 320,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: languages.length,
            itemBuilder: (_, i) {
              final l = languages[i];
              final selected = l.code == current;
              return ListTile(
                dense: true,
                leading: FlagIcon(l.code),
                title: Text(l.name, style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
                trailing: selected ? Icon(Icons.check_circle, color: Theme.of(ctx).colorScheme.primary) : null,
                onTap: () { Navigator.pop(ctx); onSelect(l.code); },
              );
            },
          ),
        ),
      ),
    );
  }

  static const Map<String, Map<String, String>> _dict = {
    'id': {
      'home': 'Beranda', 'transactions': 'Transaksi', 'assets': 'Aset', 'settings': 'Pengaturan',
      'record': 'Catat', 'add': 'Tambah', 'save': 'Simpan', 'cancel': 'Batal', 'delete': 'Hapus',
      'close': 'Tutup', 'pay': 'Bayar', 'no_tx': 'Belum ada transaksi.', 'language': 'Bahasa',
      'choose_language': 'Pilih Bahasa', 'net_worth': 'Kekayaan Bersih', 'income': 'Pemasukan',
      'expense': 'Pengeluaran', 'transfer': 'Transfer', 'quick_hint': 'Catat cepat: "kopi 25rb" atau "gaji 8jt"',
      'low_pockets': 'Kantong menipis', 'wallets': 'Dompet', 'recent_tx': 'Transaksi Terbaru',
      'search_tx': 'Cari transaksi...', 'all': 'Semua', 'in_short': 'Masuk', 'out_short': 'Keluar',
      'delete_tx_q': 'Hapus transaksi?', 'amount': 'Nominal', 'from_wallet': 'Dari Dompet',
      'wallet': 'Dompet', 'to_wallet': 'Ke Dompet', 'pocket_opt': 'Kantong (Opsional)',
      'no_pocket': 'Tanpa Kantong', 'admin_fee': 'Biaya Admin', 'category': 'Kategori', 'note': 'Catatan',
      'save_tx': 'Simpan Transaksi', 'saved_msg': 'Tercatat', 'quick_example': 'Contoh: "kopi 25rb" atau "gaji 8jt"',
      'csv_exported': 'CSV diekspor', 'tab_analytics': 'Analitik', 'tab_report': 'Laporan', 'print_pdf': 'Cetak / PDF', 'wallet_color': 'Pilih Warna', 'edit_wallet': 'Edit Dompet', 'edit_tx': 'Edit Transaksi', 'edit': 'Edit', 'wallet_summary': 'Ringkasan per Dompet', 'cat_summary': 'Ringkasan per Kategori', 'tx_list': 'Daftar Transaksi', 'active': 'Aktif', 'monthly': 'Bulanan', 'yearly': 'Tahunan', 'net_cashflow': 'Arus Kas Bersih', 'savings_rate': 'Rasio Tabungan', 'cashflow_trend': 'Tren Arus Kas', 'expense_breakdown': 'Rincian Pengeluaran', 'top_expenses': 'Pengeluaran Terbesar', 'no_expense_data': 'Belum ada pengeluaran di periode ini.', 'tab_budget': 'Anggaran', 'tab_pocket': 'Kantong',
      'tab_goal': 'Target', 'tab_gold': 'Emas', 'tab_debt': 'Utang', 'tab_recurring': 'Rutin',
      'budget_month': 'Anggaran Bulan Ini', 'unlimited': 'Bebas', 'over_limit': 'Melebihi!',
      'remaining': 'Sisa', 'paid_off': 'Lunas', 'debt': 'Utang', 'receivable': 'Piutang',
      'empty_pocket': 'Belum ada kantong anggaran.', 'empty_goal': 'Belum ada target tabungan.',
      'empty_gold': 'Belum ada catatan emas.', 'empty_debt': 'Tidak ada catatan utang atau piutang.',
      'empty_rec': 'Belum ada jadwal rutin.', 'app_account': 'Akun Aplikasi',
      'account_desc': 'Hubungkan akun Google atau buat profil lokal.', 'login_google': 'Masuk Google',
      'local_account': 'Akun Lokal', 'logout': 'Keluar', 'security_lock': 'Keamanan & Kunci Aplikasi',
      'bio_lock': 'Kunci Sidik Jari (Biometrik)', 'bio_sub': 'Gunakan sidik jari saat membuka aplikasi',
      'bio_unavail': 'Sensor biometrik tidak tersedia', 'pin_set': 'Atur PIN Keamanan (4-6 digit)',
      'pin_active': 'PIN Aktif', 'pin_sub': 'Cadangan atau kunci di Desktop', 'set': 'Atur',
      'change': 'Ubah', 'lock_now': 'Kunci Sekarang', 'my_wallets': 'Dompet Saya',
      'self_host_android': 'Self-Host Server (Android)', 'self_host_local': 'Self-Host Server Lokal',
      'port': 'Port', 'device_token': 'Token Unik Perangkat', 'server_on': 'Server Aktif', 'server_off': 'Server Nonaktif',
      'sync_to_android': 'Sinkronisasi ke Host Android', 'host_ip_port': 'IP:Port Host Android',
      'android_token': 'Token dari HP Android', 'sync_now': 'Sync 2-Arah Sekarang',
      'backup_json': 'Backup JSON', 'restore_json': 'Restore JSON', 'copy_github': 'Salin Link GitHub',
      'github_copied': 'Link GitHub disalin!', 'update_available': 'Pembaruan Tersedia',
      'check_update': 'Cek Pembaruan', 'up_to_date': 'Sudah versi terbaru', 'download_update': 'Unduh Update',
      'later': 'Nanti', 'skip_version': 'Lewati', 'about_app': 'Tentang Aplikasi',
      'open_github': 'GitHub Proyek', 'open_website': 'Website & Web App', 'tap_open': 'Ketuk untuk buka di browser',
      'app_locked': 'DompetMe Terkunci', 'enter_pin_bio': 'Masukkan PIN atau gunakan sidik jari',
      'use_bio': 'Gunakan sidik jari untuk masuk', 'wrong_pin': 'PIN salah, coba lagi',
      'unlock_bio': 'Buka dengan Sidik Jari', 'days_label': 'Interval (hari)', 'days_short': 'hr',
      'buy_price': 'Harga Beli', 'now_price': 'Harga Pasar',
      'cat_salary': 'Gaji', 'cat_bonus': 'Bonus', 'cat_food': 'Makan & Minum',
      'cat_transport': 'Transportasi', 'cat_bills': 'Tagihan & Internet', 'cat_shopping': 'Belanja',
      'cat_entertainment': 'Hiburan', 'pk_daily': 'Kebutuhan Harian', 'pk_emergency': 'Dana Darurat',
      'wl_cash': 'Dompet Tunai', 'wl_bank': 'Rekening Bank', 'wl_ewallet': 'E-Wallet',
      'wt_cash': 'Tunai', 'wt_bank': 'Bank', 'wt_ewallet': 'E-Wallet', 'wt_card': 'Kartu',
    },
    'en': {
      'home': 'Home', 'transactions': 'History', 'assets': 'Assets', 'settings': 'Settings',
      'record': 'Add', 'add': 'Add', 'save': 'Save', 'cancel': 'Cancel', 'delete': 'Delete',
      'close': 'Close', 'pay': 'Pay', 'no_tx': 'No transactions yet.', 'language': 'Language',
      'choose_language': 'Select Language', 'net_worth': 'Net Worth', 'income': 'Income',
      'expense': 'Expense', 'transfer': 'Transfer', 'quick_hint': 'Quick add: "coffee 25k" or "salary 8m"',
      'low_pockets': 'Low pockets', 'wallets': 'Wallets', 'recent_tx': 'Recent Transactions',
      'search_tx': 'Search transactions...', 'all': 'All', 'in_short': 'In', 'out_short': 'Out',
      'delete_tx_q': 'Delete transaction?', 'amount': 'Amount', 'from_wallet': 'From Wallet',
      'wallet': 'Wallet', 'to_wallet': 'To Wallet', 'pocket_opt': 'Pocket (Optional)',
      'no_pocket': 'No Pocket', 'admin_fee': 'Admin Fee', 'category': 'Category', 'note': 'Note',
      'save_tx': 'Save Transaction', 'saved_msg': 'Saved', 'quick_example': 'Example: "coffee 25k" or "salary 8m"',
      'csv_exported': 'CSV exported', 'tab_analytics': 'Analytics', 'tab_report': 'Report', 'print_pdf': 'Print / PDF', 'wallet_color': 'Choose Color', 'edit_wallet': 'Edit Wallet', 'edit_tx': 'Edit Transaction', 'edit': 'Edit', 'wallet_summary': 'Wallet Summary', 'cat_summary': 'Category Summary', 'tx_list': 'Transaction List', 'active': 'Active', 'monthly': 'Monthly', 'yearly': 'Yearly', 'net_cashflow': 'Net Cashflow', 'savings_rate': 'Savings Rate', 'cashflow_trend': 'Cashflow Trend', 'expense_breakdown': 'Expense Breakdown', 'top_expenses': 'Top Expenses', 'no_expense_data': 'No expenses in this period.', 'tab_budget': 'Budgets', 'tab_pocket': 'Pockets',
      'tab_goal': 'Goals', 'tab_gold': 'Gold', 'tab_debt': 'Debts', 'tab_recurring': 'Recurring',
      'budget_month': 'Monthly Budgets', 'unlimited': 'No Limit', 'over_limit': 'Exceeded!',
      'remaining': 'Left', 'paid_off': 'Paid', 'debt': 'Debt', 'receivable': 'Receivable',
      'empty_pocket': 'No budget pockets yet.', 'empty_goal': 'No savings goals yet.',
      'empty_gold': 'No gold holdings yet.', 'empty_debt': 'No debts or receivables.',
      'empty_rec': 'No recurring schedules.', 'app_account': 'App Account',
      'account_desc': 'Connect your Google account or create a local profile.', 'login_google': 'Google Sign-In',
      'local_account': 'Local Account', 'logout': 'Logout', 'security_lock': 'Security & App Lock',
      'bio_lock': 'Fingerprint / Biometric Lock', 'bio_sub': 'Require fingerprint when opening the app',
      'bio_unavail': 'Biometric sensor unavailable', 'pin_set': 'Set Security PIN (4-6 digits)',
      'pin_active': 'PIN Active', 'pin_sub': 'Fallback or Desktop lock screen', 'set': 'Set',
      'change': 'Change', 'lock_now': 'Lock Now', 'my_wallets': 'My Wallets',
      'self_host_android': 'Self-Host Server (Android)', 'self_host_local': 'Local Self-Host Server',
      'port': 'Port', 'device_token': 'Unique Device Token', 'server_on': 'Server Running', 'server_off': 'Server Off',
      'sync_to_android': 'Sync with Android Host', 'host_ip_port': 'Android Host IP:Port',
      'android_token': 'Token from Android', 'sync_now': 'Sync 2-Way Now',
      'backup_json': 'Backup JSON', 'restore_json': 'Restore JSON', 'copy_github': 'Copy GitHub Link',
      'github_copied': 'GitHub link copied!', 'update_available': 'Update Available',
      'check_update': 'Check for Updates', 'up_to_date': 'Already up to date', 'download_update': 'Download',
      'later': 'Later', 'skip_version': 'Skip', 'about_app': 'About App',
      'open_github': 'Project GitHub', 'open_website': 'Website & Web App', 'tap_open': 'Tap to open in browser',
      'app_locked': 'DompetMe Locked', 'enter_pin_bio': 'Enter PIN or use fingerprint',
      'use_bio': 'Use fingerprint to unlock', 'wrong_pin': 'Incorrect PIN, try again',
      'unlock_bio': 'Unlock with Fingerprint', 'days_label': 'Interval (days)', 'days_short': 'd',
      'buy_price': 'Buy Price', 'now_price': 'Market Price',
      'cat_salary': 'Salary', 'cat_bonus': 'Bonus', 'cat_food': 'Food & Drinks',
      'cat_transport': 'Transportation', 'cat_bills': 'Bills & Internet', 'cat_shopping': 'Shopping',
      'cat_entertainment': 'Entertainment', 'pk_daily': 'Daily Needs', 'pk_emergency': 'Emergency Fund',
      'wl_cash': 'Cash Wallet', 'wl_bank': 'Bank Account', 'wl_ewallet': 'E-Wallet',
      'wt_cash': 'Cash', 'wt_bank': 'Bank', 'wt_ewallet': 'E-Wallet', 'wt_card': 'Card',
    },
    'ms': {
      'home': 'Utama', 'transactions': 'Transaksi', 'assets': 'Aset', 'settings': 'Tetapan',
      'record': 'Rekod', 'add': 'Tambah', 'save': 'Simpan', 'cancel': 'Batal', 'delete': 'Padam',
      'close': 'Tutup', 'pay': 'Bayar', 'no_tx': 'Tiada transaksi lagi.', 'language': 'Bahasa',
      'choose_language': 'Pilih Bahasa', 'net_worth': 'Nilai Bersih', 'income': 'Pendapatan',
      'expense': 'Perbelanjaan', 'transfer': 'Pindahan', 'wallets': 'Dompet', 'recent_tx': 'Transaksi Terkini',
      'all': 'Semua', 'in_short': 'Masuk', 'out_short': 'Keluar', 'tab_budget': 'Bajet', 'tab_pocket': 'Poket',
      'tab_goal': 'Sasaran', 'tab_gold': 'Emas', 'tab_debt': 'Hutang', 'tab_recurring': 'Berulang',
      'budget_month': 'Bajet Bulan Ini', 'unlimited': 'Bebas', 'over_limit': 'Melebihi Had!',
      'remaining': 'Baki', 'paid_off': 'Selesai', 'debt': 'Hutang', 'receivable': 'Piutang',
      'update_available': 'Kemas Kini Tersedia', 'check_update': 'Semak Kemas Kini',
      'up_to_date': 'Sudah versi terkini', 'download_update': 'Muat Turun', 'later': 'Nanti', 'skip_version': 'Langkau',
      'about_app': 'Tentang Aplikasi', 'open_github': 'GitHub Projek', 'open_website': 'Laman Web',
      'days_label': 'Sela (hari)', 'days_short': 'hr', 'buy_price': 'Harga Beli', 'now_price': 'Harga Pasaran',
      'cat_salary': 'Gaji', 'cat_bonus': 'Bonus', 'cat_food': 'Makan & Minum',
      'cat_transport': 'Pengangkutan', 'cat_bills': 'Bil & Internet', 'cat_shopping': 'Beli-belah',
      'cat_entertainment': 'Hiburan', 'pk_daily': 'Keperluan Harian', 'pk_emergency': 'Dana Kecemasan',
      'wl_cash': 'Dompet Tunai', 'wl_bank': 'Akaun Bank', 'wl_ewallet': 'E-Dompet',
      'wt_cash': 'Tunai', 'wt_bank': 'Bank', 'wt_ewallet': 'E-Dompet', 'wt_card': 'Kad',
    },
    'ar': {
      'home': 'الرئيسية', 'transactions': 'المعاملات', 'assets': 'الأصول', 'settings': 'الإعدادات',
      'record': 'إضافة', 'add': 'إضافة', 'save': 'حفظ', 'cancel': 'إلغاء', 'delete': 'حذف',
      'close': 'إغلاق', 'pay': 'دفع', 'no_tx': 'لا توجد معاملات بعد.', 'language': 'اللغة',
      'choose_language': 'اختر اللغة', 'net_worth': 'صافي الثروة', 'income': 'الدخل',
      'expense': 'المصروفات', 'transfer': 'تحويل', 'wallets': 'المحافظ', 'recent_tx': 'أحدث المعاملات',
      'all': 'الكل', 'in_short': 'دخل', 'out_short': 'صرف', 'tab_budget': 'الميزانية', 'tab_pocket': 'الجيوب',
      'tab_goal': 'الأهداف', 'tab_gold': 'الذهب', 'tab_debt': 'الديون', 'tab_recurring': 'المتكررة',
      'budget_month': 'ميزانية الشهر', 'unlimited': 'غير محدود', 'over_limit': 'تجاوز الحد!',
      'remaining': 'المتبقي', 'paid_off': 'مسدد', 'debt': 'دين', 'receivable': 'مستحق لي',
      'about_app': 'حول التطبيق', 'check_update': 'تحقق من التحديثات', 'days_short': 'ي',
      'cat_salary': 'الراتب', 'cat_bonus': 'مكافأة', 'cat_food': 'طعام وشراب',
      'cat_transport': 'المواصلات', 'cat_bills': 'الفواتير والإنترنت', 'cat_shopping': 'التسوق',
      'cat_entertainment': 'الترفيه', 'pk_daily': 'الاحتياجات اليومية', 'pk_emergency': 'صندوق الطوارئ',
      'wl_cash': 'محفظة نقدية', 'wl_bank': 'حساب بنكي', 'wl_ewallet': 'محفظة إلكترونية',
      'wt_cash': 'نقدي', 'wt_bank': 'بنك', 'wt_ewallet': 'إلكترونية', 'wt_card': 'بطاقة',
    },
    'zh': {
      'home': '首页', 'transactions': '记录', 'assets': '资产', 'settings': '设置',
      'record': '记一笔', 'add': '添加', 'save': '保存', 'cancel': '取消', 'delete': '删除',
      'close': '关闭', 'pay': '还款', 'no_tx': '暂无交易记录。', 'language': '语言',
      'choose_language': '选择语言', 'net_worth': '净资产', 'income': '收入',
      'expense': '支出', 'transfer': '转账', 'wallets': '我的钱包', 'recent_tx': '最近交易',
      'all': '全部', 'in_short': '收入', 'out_short': '支出', 'tab_budget': '预算', 'tab_pocket': '分袋',
      'tab_goal': '目标', 'tab_gold': '黄金', 'tab_debt': '借贷', 'tab_recurring': '周期',
      'budget_month': '本月预算', 'unlimited': '无限制', 'over_limit': '超支！',
      'remaining': '剩余', 'paid_off': '已结清', 'debt': '欠款', 'receivable': '应收',
      'about_app': '关于应用', 'check_update': '检查更新', 'days_short': '天',
      'cat_salary': '工资', 'cat_bonus': '奖金', 'cat_food': '餐饮',
      'cat_transport': '交通', 'cat_bills': '账单与网络', 'cat_shopping': '购物',
      'cat_entertainment': '娱乐', 'pk_daily': '日常开支', 'pk_emergency': '应急基金',
      'wl_cash': '现金钱包', 'wl_bank': '银行账户', 'wl_ewallet': '电子钱包',
      'wt_cash': '现金', 'wt_bank': '银行', 'wt_ewallet': '电子钱包', 'wt_card': '银行卡',
    },
    'ja': {
      'home': 'ホーム', 'transactions': '履歴', 'assets': '資産', 'settings': '設定',
      'record': '記録', 'add': '追加', 'save': '保存', 'cancel': 'キャンセル', 'delete': '削除',
      'close': '閉じる', 'pay': '支払う', 'no_tx': '取引はまだありません。', 'language': '言語',
      'choose_language': '言語を選択', 'net_worth': '純資産', 'income': '収入',
      'expense': '支出', 'transfer': '振替', 'wallets': 'ウォレット', 'recent_tx': '最近の取引',
      'all': 'すべて', 'in_short': '収入', 'out_short': '支出', 'tab_budget': '予算', 'tab_pocket': 'ポケット',
      'tab_goal': '目標', 'tab_gold': '金', 'tab_debt': '貸借', 'tab_recurring': '定期',
      'budget_month': '今月の予算', 'unlimited': '制限なし', 'over_limit': '超過！',
      'remaining': '残り', 'paid_off': '完済', 'debt': '借入', 'receivable': '貸付',
      'about_app': 'アプリについて', 'check_update': '更新を確認', 'days_short': '日',
      'cat_salary': '給与', 'cat_bonus': 'ボーナス', 'cat_food': '食費',
      'cat_transport': '交通費', 'cat_bills': '光熱費・通信', 'cat_shopping': '買い物',
      'cat_entertainment': '娯楽', 'pk_daily': '生活費', 'pk_emergency': '緊急資金',
      'wl_cash': '現金', 'wl_bank': '銀行口座', 'wl_ewallet': '電子マネー',
      'wt_cash': '現金', 'wt_bank': '銀行', 'wt_ewallet': '電子マネー', 'wt_card': 'カード',
    },
    'ko': {
      'home': '홈', 'transactions': '내역', 'assets': '자산', 'settings': '설정',
      'record': '기록', 'add': '추가', 'save': '저장', 'cancel': '취소', 'delete': '삭제',
      'close': '닫기', 'pay': '상환', 'no_tx': '거래 내역이 없습니다.', 'language': '언어',
      'choose_language': '언어 선택', 'net_worth': '순자산', 'income': '수입',
      'expense': '지출', 'transfer': '이체', 'wallets': '지갑', 'recent_tx': '최근 거래',
      'all': '전체', 'in_short': '수입', 'out_short': '지출', 'tab_budget': '예산', 'tab_pocket': '포켓',
      'tab_goal': '목표', 'tab_gold': '금', 'tab_debt': '채무', 'tab_recurring': '정기',
      'budget_month': '이번 달 예산', 'unlimited': '무제한', 'over_limit': '초과!',
      'remaining': '남음', 'paid_off': '완료', 'debt': '부채', 'receivable': '받을 돈',
      'about_app': '앱 정보', 'check_update': '업데이트 확인', 'days_short': '일',
      'cat_salary': '급여', 'cat_bonus': '보너스', 'cat_food': '식비',
      'cat_transport': '교통', 'cat_bills': '공과금/인터넷', 'cat_shopping': '쇼핑',
      'cat_entertainment': '여가', 'pk_daily': '생활비', 'pk_emergency': '비상금',
      'wl_cash': '현금 지갑', 'wl_bank': '은행 계좌', 'wl_ewallet': '전자지갑',
      'wt_cash': '현금', 'wt_bank': '은행', 'wt_ewallet': '전자지갑', 'wt_card': '카드',
    },
    'es': {
      'home': 'Inicio', 'transactions': 'Historial', 'assets': 'Activos', 'settings': 'Ajustes',
      'record': 'Añadir', 'add': 'Añadir', 'save': 'Guardar', 'cancel': 'Cancelar', 'delete': 'Eliminar',
      'close': 'Cerrar', 'pay': 'Pagar', 'no_tx': 'Sin transacciones.', 'language': 'Idioma',
      'choose_language': 'Seleccionar Idioma', 'net_worth': 'Patrimonio Neto', 'income': 'Ingresos',
      'expense': 'Gastos', 'transfer': 'Transferir', 'wallets': 'Billeteras', 'recent_tx': 'Recientes',
      'all': 'Todo', 'in_short': 'Entrada', 'out_short': 'Salida', 'tab_budget': 'Presupuestos', 'tab_pocket': 'Bolsillos',
      'tab_goal': 'Metas', 'tab_gold': 'Oro', 'tab_debt': 'Deudas', 'tab_recurring': 'Recurrentes',
      'budget_month': 'Presupuesto Mensual', 'unlimited': 'Sin Límite', 'over_limit': '¡Excedido!',
      'remaining': 'Restante', 'paid_off': 'Pagado', 'debt': 'Deuda', 'receivable': 'Por Cobrar',
      'about_app': 'Acerca de', 'check_update': 'Buscar Actualizaciones', 'days_short': 'd',
      'cat_salary': 'Salario', 'cat_bonus': 'Bono', 'cat_food': 'Comida y Bebida',
      'cat_transport': 'Transporte', 'cat_bills': 'Facturas e Internet', 'cat_shopping': 'Compras',
      'cat_entertainment': 'Entretenimiento', 'pk_daily': 'Gastos Diarios', 'pk_emergency': 'Fondo de Emergencia',
      'wl_cash': 'Efectivo', 'wl_bank': 'Cuenta Bancaria', 'wl_ewallet': 'Billetera Digital',
      'wt_cash': 'Efectivo', 'wt_bank': 'Banco', 'wt_ewallet': 'Digital', 'wt_card': 'Tarjeta',
    },
    'fr': {
      'home': 'Accueil', 'transactions': 'Historique', 'assets': 'Actifs', 'settings': 'Paramètres',
      'record': 'Ajouter', 'add': 'Ajouter', 'save': 'Enregistrer', 'cancel': 'Annuler', 'delete': 'Supprimer',
      'close': 'Fermer', 'pay': 'Payer', 'no_tx': 'Aucune transaction.', 'language': 'Langue',
      'choose_language': 'Choisir la Langue', 'net_worth': 'Valeur Nette', 'income': 'Revenus',
      'expense': 'Dépenses', 'transfer': 'Transfert', 'wallets': 'Portefeuilles', 'recent_tx': 'Récentes',
      'all': 'Tout', 'in_short': 'Entrée', 'out_short': 'Sortie', 'tab_budget': 'Budgets', 'tab_pocket': 'Poches',
      'tab_goal': 'Objectifs', 'tab_gold': 'Or', 'tab_debt': 'Dettes', 'tab_recurring': 'Récurrents',
      'budget_month': 'Budgets du Mois', 'unlimited': 'Sans Limite', 'over_limit': 'Dépassé !',
      'remaining': 'Reste', 'paid_off': 'Payé', 'debt': 'Dette', 'receivable': 'Créance',
      'about_app': 'À Propos', 'check_update': 'Vérifier les Mises à Jour', 'days_short': 'j',
      'cat_salary': 'Salaire', 'cat_bonus': 'Prime', 'cat_food': 'Repas & Boissons',
      'cat_transport': 'Transport', 'cat_bills': 'Factures & Internet', 'cat_shopping': 'Achats',
      'cat_entertainment': 'Loisirs', 'pk_daily': 'Besoins Quotidiens', 'pk_emergency': 'Fonds d\'Urgence',
      'wl_cash': 'Espèces', 'wl_bank': 'Compte Bancaire', 'wl_ewallet': 'Portefeuille Num.',
      'wt_cash': 'Espèces', 'wt_bank': 'Banque', 'wt_ewallet': 'Numérique', 'wt_card': 'Carte',
    },
    'de': {
      'home': 'Start', 'transactions': 'Verlauf', 'assets': 'Vermögen', 'settings': 'Einstellungen',
      'record': 'Neu', 'add': 'Hinzufügen', 'save': 'Speichern', 'cancel': 'Abbrechen', 'delete': 'Löschen',
      'close': 'Schließen', 'pay': 'Zahlen', 'no_tx': 'Noch keine Buchungen.', 'language': 'Sprache',
      'choose_language': 'Sprache wählen', 'net_worth': 'Reinvermögen', 'income': 'Einnahmen',
      'expense': 'Ausgaben', 'transfer': 'Umbuchen', 'wallets': 'Konten', 'recent_tx': 'Letzte Buchungen',
      'all': 'Alle', 'in_short': 'Ein', 'out_short': 'Aus', 'tab_budget': 'Budgets', 'tab_pocket': 'Töpfe',
      'tab_goal': 'Ziele', 'tab_gold': 'Gold', 'tab_debt': 'Schulden', 'tab_recurring': 'Daueraufträge',
      'budget_month': 'Monatsbudgets', 'unlimited': 'Unbegrenzt', 'over_limit': 'Überschritten!',
      'remaining': 'Übrig', 'paid_off': 'Bezahlt', 'debt': 'Schuld', 'receivable': 'Forderung',
      'about_app': 'Über die App', 'check_update': 'Nach Updates suchen', 'days_short': 'T',
      'cat_salary': 'Gehalt', 'cat_bonus': 'Bonus', 'cat_food': 'Essen & Trinken',
      'cat_transport': 'Transport', 'cat_bills': 'Rechnungen & Internet', 'cat_shopping': 'Einkaufen',
      'cat_entertainment': 'Unterhaltung', 'pk_daily': 'Täglicher Bedarf', 'pk_emergency': 'Notgroschen',
      'wl_cash': 'Bargeld', 'wl_bank': 'Bankkonto', 'wl_ewallet': 'E-Wallet',
      'wt_cash': 'Bargeld', 'wt_bank': 'Bank', 'wt_ewallet': 'E-Wallet', 'wt_card': 'Karte',
    },
  };
}
