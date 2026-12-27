import 'dart:io';
import 'dart:math';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show sqfliteFfiInit, databaseFactoryFfi;
import 'package:uuid/uuid.dart';
import '../models/finance_models.dart';

class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();
  static Database? _db;
  static const _uuid = Uuid();

  Future<Database> get database async => _db ??= await _initDb();

  Future<String> getDbFilePath() async {
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) await dir.create(recursive: true);
    return p.join(dir.path, 'dompetme.db');
  }

  Future<Database> _initDb() async {
    if (Platform.isLinux || Platform.isWindows) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    return openDatabase(
      await getDbFilePath(),
      version: 3,
      onCreate: (db, _) async {
        await _createAllTables(db);
        await _seedDefaultData(db);
      },
      onUpgrade: (db, oldV, _) async {
        if (oldV < 3) { await db.execute('CREATE TABLE IF NOT EXISTS app_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)'); }
        if (oldV < 2) {
          await _createAllTables(db);
          try { await db.execute('ALTER TABLE transactions ADD COLUMN pocket_id TEXT'); } catch (_) {}
        }
      },
    );
  }

  Future<void> _createAllTables(Database db) async {
    await db.execute('CREATE TABLE IF NOT EXISTS wallets (id TEXT PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL, initial_balance REAL NOT NULL DEFAULT 0, color_value INTEGER NOT NULL, updated_at TEXT NOT NULL, is_deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE IF NOT EXISTS pockets (id TEXT PRIMARY KEY, wallet_id TEXT NOT NULL, name TEXT NOT NULL, monthly_budget REAL NOT NULL DEFAULT 0, low_threshold REAL NOT NULL DEFAULT 50000, updated_at TEXT NOT NULL, is_deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE IF NOT EXISTS categories (id TEXT PRIMARY KEY, name TEXT NOT NULL, type TEXT NOT NULL, budget_limit REAL NOT NULL DEFAULT 0, updated_at TEXT NOT NULL, is_deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE IF NOT EXISTS transactions (id TEXT PRIMARY KEY, wallet_id TEXT NOT NULL, to_wallet_id TEXT, pocket_id TEXT, category_id TEXT, type TEXT NOT NULL, amount REAL NOT NULL, admin_fee REAL NOT NULL DEFAULT 0, note TEXT, date TEXT NOT NULL, updated_at TEXT NOT NULL, is_deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE IF NOT EXISTS goals (id TEXT PRIMARY KEY, name TEXT NOT NULL, target_amount REAL NOT NULL, saved_amount REAL NOT NULL DEFAULT 0, deadline TEXT, updated_at TEXT NOT NULL, is_deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE IF NOT EXISTS debts (id TEXT PRIMARY KEY, person_or_name TEXT NOT NULL, kind TEXT NOT NULL, total_amount REAL NOT NULL, paid_amount REAL NOT NULL DEFAULT 0, due_date TEXT, note TEXT, updated_at TEXT NOT NULL, is_deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE IF NOT EXISTS gold_holdings (id TEXT PRIMARY KEY, label TEXT NOT NULL, grams REAL NOT NULL, buy_price_per_gram REAL NOT NULL, current_price_per_gram REAL NOT NULL, updated_at TEXT NOT NULL, is_deleted INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE IF NOT EXISTS app_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    await db.execute('CREATE TABLE IF NOT EXISTS recurring_rules (id TEXT PRIMARY KEY, title TEXT NOT NULL, type TEXT NOT NULL, wallet_id TEXT NOT NULL, category_id TEXT, amount REAL NOT NULL, interval_days INTEGER NOT NULL DEFAULT 30, next_due_date TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, updated_at TEXT NOT NULL, is_deleted INTEGER NOT NULL DEFAULT 0)');
  }

  Future<void> _seedDefaultData(Database db) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final bankId = _uuid.v4();
    for (final w in [
      Wallet(id: _uuid.v4(), name: 'Dompet Tunai', type: 'Tunai', initialBalance: 0, colorValue: 0xFF10B981, updatedAt: now),
      Wallet(id: bankId, name: 'Rekening Bank', type: 'Bank', initialBalance: 0, colorValue: 0xFF3B82F6, updatedAt: now),
      Wallet(id: _uuid.v4(), name: 'E-Wallet', type: 'E-Wallet', initialBalance: 0, colorValue: 0xFF8B5CF6, updatedAt: now),
    ]) { await db.insert('wallets', w.toMap()); }

    await db.insert('pockets', Pocket(id: _uuid.v4(), walletId: bankId, name: 'Kebutuhan Harian', monthlyBudget: 1500000, lowThreshold: 100000, updatedAt: now).toMap());
    await db.insert('pockets', Pocket(id: _uuid.v4(), walletId: bankId, name: 'Dana Darurat', monthlyBudget: 500000, lowThreshold: 100000, updatedAt: now).toMap());

    for (final c in [
      CategoryItem(id: _uuid.v4(), name: 'Gaji', type: 'income', updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Bonus', type: 'income', updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Makan & Minum', type: 'expense', budgetLimit: 1500000, updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Transportasi', type: 'expense', budgetLimit: 500000, updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Tagihan & Internet', type: 'expense', budgetLimit: 800000, updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Belanja', type: 'expense', budgetLimit: 1000000, updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Hiburan', type: 'expense', budgetLimit: 400000, updatedAt: now),
    ]) { await db.insert('categories', c.toMap()); }
  }

  Future<List<Wallet>> getWallets() async {
    final db = await database;
    final wallets = (await db.query('wallets', where: 'is_deleted = 0')).map(Wallet.fromMap).toList();
    final txs = (await db.query('transactions', where: 'is_deleted = 0')).map(TransactionItem.fromMap).toList();
    for (final w in wallets) {
      double bal = w.initialBalance;
      for (final t in txs) {
        if (t.type == 'income' && t.walletId == w.id) bal += t.amount;
        if (t.type == 'expense' && t.walletId == w.id) bal -= t.amount;
        if (t.type == 'transfer') {
          if (t.walletId == w.id) bal -= (t.amount + t.adminFee);
          if (t.toWalletId == w.id) bal += t.amount;
        }
      }
      w.currentBalance = bal;
    }
    return wallets;
  }

  Future<List<Pocket>> getPockets() async {
    final db = await database;
    final pockets = (await db.query('pockets', where: 'is_deleted = 0')).map(Pocket.fromMap).toList();
    final txs = (await db.query('transactions', where: 'is_deleted = 0')).map(TransactionItem.fromMap).toList();
    final now = DateTime.now();
    for (final pk in pockets) {
      double spent = 0;
      for (final t in txs) {
        final dt = DateTime.parse(t.date).toLocal();
        if (t.pocketId == pk.id && dt.year == now.year && dt.month == now.month) {
          if (t.type == 'expense') spent += t.amount;
          if (t.type == 'income') spent -= t.amount;
        }
      }
      pk.currentBalance = pk.monthlyBudget - spent;
    }
    return pockets;
  }

  Future<List<CategoryItem>> getCategories() async => (await (await database).query('categories', where: 'is_deleted = 0')).map(CategoryItem.fromMap).toList();
  Future<List<TransactionItem>> getTransactions() async => (await (await database).query('transactions', where: 'is_deleted = 0', orderBy: 'date DESC')).map(TransactionItem.fromMap).toList();
  Future<List<SavingsGoal>> getGoals() async => (await (await database).query('goals', where: 'is_deleted = 0')).map(SavingsGoal.fromMap).toList();
  Future<List<DebtItem>> getDebts() async => (await (await database).query('debts', where: 'is_deleted = 0')).map(DebtItem.fromMap).toList();
  Future<List<GoldHolding>> getGoldHoldings() async => (await (await database).query('gold_holdings', where: 'is_deleted = 0')).map(GoldHolding.fromMap).toList();
  Future<List<RecurringRule>> getRecurringRules() async => (await (await database).query('recurring_rules', where: 'is_deleted = 0')).map(RecurringRule.fromMap).toList();

  Future<void> processDueRecurringRules() async {
    final db = await database;
    final now = DateTime.now().toUtc();
    for (final r in await getRecurringRules()) {
      if (!r.isActive) continue;
      DateTime due = DateTime.parse(r.nextDueDate).toUtc();
      int guard = 0;
      while (!due.isAfter(now) && guard < 12) {
        await upsertTransaction(TransactionItem(id: _uuid.v4(), walletId: r.walletId, categoryId: r.categoryId, type: r.type, amount: r.amount, note: '[Otomatis] ${r.title}', date: due.toIso8601String(), updatedAt: now.toIso8601String()));
        due = due.add(Duration(days: r.intervalDays));
        guard++;
      }
      if (guard > 0) {
        await db.update('recurring_rules', {'next_due_date': due.toIso8601String(), 'updated_at': now.toIso8601String()}, where: 'id = ?', whereArgs: [r.id]);
      }
    }
  }

  Future<void> upsertWallet(Wallet w) async => (await database).insert('wallets', w.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> upsertPocket(Pocket pk) async => (await database).insert('pockets', pk.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> upsertCategory(CategoryItem c) async => (await database).insert('categories', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> upsertTransaction(TransactionItem t) async => (await database).insert('transactions', t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> upsertGoal(SavingsGoal g) async => (await database).insert('goals', g.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> upsertDebt(DebtItem d) async => (await database).insert('debts', d.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> upsertGold(GoldHolding g) async => (await database).insert('gold_holdings', g.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> upsertRecurring(RecurringRule r) async => (await database).insert('recurring_rules', r.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<void> softDelete(String table, String id) async => (await database).update(table, {'is_deleted': 1, 'updated_at': DateTime.now().toUtc().toIso8601String()}, where: 'id = ?', whereArgs: [id]);

  Future<Map<String, dynamic>> exportAllForSync() async {
    final db = await database;
    return {
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      for (final tbl in ['wallets', 'pockets', 'categories', 'transactions', 'goals', 'debts', 'gold_holdings', 'recurring_rules'])
        tbl: await db.query(tbl),
    };
  }

  Future<void> mergeSyncData(Map<String, dynamic> remote) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final tbl in ['wallets', 'pockets', 'categories', 'transactions', 'goals', 'debts', 'gold_holdings', 'recurring_rules']) {
        for (final raw in (remote[tbl] as List? ?? [])) {
          final row = Map<String, dynamic>.from(raw as Map);
          final id = row['id'] as String;
          final existing = await txn.query(tbl, where: 'id = ?', whereArgs: [id], limit: 1);
          if (existing.isEmpty) {
            await txn.insert(tbl, row);
          } else if (DateTime.parse(row['updated_at'] as String).isAfter(DateTime.parse(existing.first['updated_at'] as String))) {
            await txn.update(tbl, row, where: 'id = ?', whereArgs: [id]);
          }
        }
      }
    });
  }

  Future<String?> getSetting(String key) async {
    final rows = await (await database).query('app_settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    await (await database).insert('app_settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteSetting(String key) async {
    await (await database).delete('app_settings', where: 'key = ?', whereArgs: [key]);
  }

  String generateRandomToken() {
    const chars = 'abcdefghijkmnpqrstuvwxyz23456789';
    final rnd = Random.secure();
    return 'dm-' + List.generate(10, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Future<String> getOrCreateSelfHostToken() async {
    final existing = await getSetting('self_host_token');
    if (existing != null && existing.trim().isNotEmpty) return existing.trim();
    final fresh = generateRandomToken();
    await setSetting('self_host_token', fresh);
    return fresh;
  }
}
