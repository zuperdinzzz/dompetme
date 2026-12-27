import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show sqfliteFfiInit, databaseFactoryFfi;
import 'package:uuid/uuid.dart';
import '../models/finance_models.dart';

class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();
  static Database? _db;
  static const _uuid = Uuid();

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<String> getDbFilePath() async {
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return p.join(dir.path, 'dompetme.db');
  }

  Future<Database> _initDb() async {
    if (Platform.isLinux || Platform.isWindows) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDbFilePath();
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE wallets (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            initial_balance REAL NOT NULL DEFAULT 0,
            color_value INTEGER NOT NULL,
            updated_at TEXT NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE categories (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            budget_limit REAL NOT NULL DEFAULT 0,
            updated_at TEXT NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE transactions (
            id TEXT PRIMARY KEY,
            wallet_id TEXT NOT NULL,
            to_wallet_id TEXT,
            category_id TEXT,
            type TEXT NOT NULL,
            amount REAL NOT NULL,
            admin_fee REAL NOT NULL DEFAULT 0,
            note TEXT,
            date TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await _seedDefaultData(db);
      },
    );
  }

  Future<void> _seedDefaultData(Database db) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final wallets = [
      Wallet(id: _uuid.v4(), name: 'Dompet Tunai', type: 'Tunai', initialBalance: 0, colorValue: 0xFF10B981, updatedAt: now),
      Wallet(id: _uuid.v4(), name: 'Rekening Bank', type: 'Bank', initialBalance: 0, colorValue: 0xFF3B82F6, updatedAt: now),
      Wallet(id: _uuid.v4(), name: 'E-Wallet', type: 'E-Wallet', initialBalance: 0, colorValue: 0xFF8B5CF6, updatedAt: now),
    ];
    for (final w in wallets) {
      await db.insert('wallets', w.toMap());
    }

    final categories = [
      CategoryItem(id: _uuid.v4(), name: 'Gaji', type: 'income', updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Bonus', type: 'income', updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Makan & Minum', type: 'expense', budgetLimit: 1500000, updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Transportasi', type: 'expense', budgetLimit: 500000, updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Tagihan & Internet', type: 'expense', budgetLimit: 800000, updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Belanja', type: 'expense', budgetLimit: 1000000, updatedAt: now),
      CategoryItem(id: _uuid.v4(), name: 'Hiburan', type: 'expense', budgetLimit: 400000, updatedAt: now),
    ];
    for (final c in categories) {
      await db.insert('categories', c.toMap());
    }
  }

  Future<List<Wallet>> getWallets() async {
    final db = await database;
    final walletMaps = await db.query('wallets', where: 'is_deleted = 0');
    final txMaps = await db.query('transactions', where: 'is_deleted = 0');

    final wallets = walletMaps.map(Wallet.fromMap).toList();
    final txs = txMaps.map(TransactionItem.fromMap).toList();

    for (final w in wallets) {
      double bal = w.initialBalance;
      for (final t in txs) {
        if (t.type == 'income' && t.walletId == w.id) {
          bal += t.amount;
        } else if (t.type == 'expense' && t.walletId == w.id) {
          bal -= t.amount;
        } else if (t.type == 'transfer') {
          if (t.walletId == w.id) bal -= (t.amount + t.adminFee);
          if (t.toWalletId == w.id) bal += t.amount;
        }
      }
      w.currentBalance = bal;
    }
    return wallets;
  }

  Future<List<CategoryItem>> getCategories() async {
    final db = await database;
    final maps = await db.query('categories', where: 'is_deleted = 0');
    return maps.map(CategoryItem.fromMap).toList();
  }

  Future<List<TransactionItem>> getTransactions() async {
    final db = await database;
    final maps = await db.query('transactions', where: 'is_deleted = 0', orderBy: 'date DESC');
    return maps.map(TransactionItem.fromMap).toList();
  }

  Future<void> upsertWallet(Wallet w) async {
    final db = await database;
    await db.insert('wallets', w.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> upsertCategory(CategoryItem c) async {
    final db = await database;
    await db.insert('categories', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> upsertTransaction(TransactionItem t) async {
    final db = await database;
    await db.insert('transactions', t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> softDeleteTransaction(String id) async {
    final db = await database;
    await db.update(
      'transactions',
      {'is_deleted': 1, 'updated_at': DateTime.now().toUtc().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, dynamic>> exportAllForSync() async {
    final db = await database;
    return {
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'wallets': await db.query('wallets'),
      'categories': await db.query('categories'),
      'transactions': await db.query('transactions'),
    };
  }

  Future<void> mergeSyncData(Map<String, dynamic> remote) async {
    final db = await database;
    await db.transaction((txn) async {
      await _mergeTable(txn, 'wallets', remote['wallets'] as List? ?? []);
      await _mergeTable(txn, 'categories', remote['categories'] as List? ?? []);
      await _mergeTable(txn, 'transactions', remote['transactions'] as List? ?? []);
    });
  }

  Future<void> _mergeTable(Transaction txn, String table, List<dynamic> rows) async {
    for (final raw in rows) {
      final row = Map<String, dynamic>.from(raw as Map);
      final id = row['id'] as String;
      final remoteTime = DateTime.parse(row['updated_at'] as String);
      final existing = await txn.query(table, where: 'id = ?', whereArgs: [id], limit: 1);
      if (existing.isEmpty) {
        await txn.insert(table, row);
      } else {
        final localTime = DateTime.parse(existing.first['updated_at'] as String);
        if (remoteTime.isAfter(localTime)) {
          await txn.update(table, row, where: 'id = ?', whereArgs: [id]);
        }
      }
    }
  }
}
