class Wallet {
  final String id;
  final String name;
  final String type;
  final double initialBalance;
  final int colorValue;
  final String updatedAt;
  final bool isDeleted;
  double currentBalance;

  Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.colorValue,
    required this.updatedAt,
    this.isDeleted = false,
    this.currentBalance = 0,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'initial_balance': initialBalance,
        'color_value': colorValue,
        'updated_at': updatedAt,
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory Wallet.fromMap(Map<String, dynamic> map) => Wallet(
        id: map['id'],
        name: map['name'],
        type: map['type'],
        initialBalance: (map['initial_balance'] as num).toDouble(),
        colorValue: map['color_value'] as int,
        updatedAt: map['updated_at'],
        isDeleted: (map['is_deleted'] ?? 0) == 1,
      );
}

class CategoryItem {
  final String id;
  final String name;
  final String type;
  final double budgetLimit;
  final String updatedAt;
  final bool isDeleted;

  CategoryItem({
    required this.id,
    required this.name,
    required this.type,
    this.budgetLimit = 0,
    required this.updatedAt,
    this.isDeleted = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'budget_limit': budgetLimit,
        'updated_at': updatedAt,
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory CategoryItem.fromMap(Map<String, dynamic> map) => CategoryItem(
        id: map['id'],
        name: map['name'],
        type: map['type'],
        budgetLimit: (map['budget_limit'] ?? 0 as num).toDouble(),
        updatedAt: map['updated_at'],
        isDeleted: (map['is_deleted'] ?? 0) == 1,
      );
}

class TransactionItem {
  final String id;
  final String walletId;
  final String? toWalletId;
  final String? categoryId;
  final String type;
  final double amount;
  final double adminFee;
  final String note;
  final String date;
  final String updatedAt;
  final bool isDeleted;

  TransactionItem({
    required this.id,
    required this.walletId,
    this.toWalletId,
    this.categoryId,
    required this.type,
    required this.amount,
    this.adminFee = 0,
    required this.note,
    required this.date,
    required this.updatedAt,
    this.isDeleted = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'wallet_id': walletId,
        'to_wallet_id': toWalletId,
        'category_id': categoryId,
        'type': type,
        'amount': amount,
        'admin_fee': adminFee,
        'note': note,
        'date': date,
        'updated_at': updatedAt,
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory TransactionItem.fromMap(Map<String, dynamic> map) => TransactionItem(
        id: map['id'],
        walletId: map['wallet_id'],
        toWalletId: map['to_wallet_id'],
        categoryId: map['category_id'],
        type: map['type'],
        amount: (map['amount'] as num).toDouble(),
        adminFee: (map['admin_fee'] ?? 0 as num).toDouble(),
        note: map['note'] ?? '',
        date: map['date'],
        updatedAt: map['updated_at'],
        isDeleted: (map['is_deleted'] ?? 0) == 1,
      );
}
