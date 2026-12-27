class Wallet {
  final String id, name, type, updatedAt;
  final double initialBalance;
  final int colorValue;
  final bool isDeleted;
  double currentBalance;

  Wallet({required this.id, required this.name, required this.type, required this.initialBalance, required this.colorValue, required this.updatedAt, this.isDeleted = false, this.currentBalance = 0});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'type': type, 'initial_balance': initialBalance, 'color_value': colorValue, 'updated_at': updatedAt, 'is_deleted': isDeleted ? 1 : 0};
  factory Wallet.fromMap(Map<String, dynamic> m) => Wallet(id: m['id'], name: m['name'], type: m['type'], initialBalance: (m['initial_balance'] as num).toDouble(), colorValue: m['color_value'] as int, updatedAt: m['updated_at'], isDeleted: (m['is_deleted'] ?? 0) == 1);
}

class Pocket {
  final String id, walletId, name, updatedAt;
  final double monthlyBudget, lowThreshold;
  final bool isDeleted;
  double currentBalance;

  Pocket({required this.id, required this.walletId, required this.name, this.monthlyBudget = 0, this.lowThreshold = 50000, required this.updatedAt, this.isDeleted = false, this.currentBalance = 0});

  Map<String, dynamic> toMap() => {'id': id, 'wallet_id': walletId, 'name': name, 'monthly_budget': monthlyBudget, 'low_threshold': lowThreshold, 'updated_at': updatedAt, 'is_deleted': isDeleted ? 1 : 0};
  factory Pocket.fromMap(Map<String, dynamic> m) => Pocket(id: m['id'], walletId: m['wallet_id'], name: m['name'], monthlyBudget: ((m['monthly_budget'] ?? 0) as num).toDouble(), lowThreshold: ((m['low_threshold'] ?? 50000) as num).toDouble(), updatedAt: m['updated_at'], isDeleted: (m['is_deleted'] ?? 0) == 1);
}

class CategoryItem {
  final String id, name, type, updatedAt;
  final double budgetLimit;
  final bool isDeleted;

  CategoryItem({required this.id, required this.name, required this.type, this.budgetLimit = 0, required this.updatedAt, this.isDeleted = false});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'type': type, 'budget_limit': budgetLimit, 'updated_at': updatedAt, 'is_deleted': isDeleted ? 1 : 0};
  factory CategoryItem.fromMap(Map<String, dynamic> m) => CategoryItem(id: m['id'], name: m['name'], type: m['type'], budgetLimit: ((m['budget_limit'] ?? 0) as num).toDouble(), updatedAt: m['updated_at'], isDeleted: (m['is_deleted'] ?? 0) == 1);
}

class TransactionItem {
  final String id, walletId, type, note, date, updatedAt;
  final String? toWalletId, pocketId, categoryId;
  final double amount, adminFee;
  final bool isDeleted;

  TransactionItem({required this.id, required this.walletId, this.toWalletId, this.pocketId, this.categoryId, required this.type, required this.amount, this.adminFee = 0, required this.note, required this.date, required this.updatedAt, this.isDeleted = false});

  Map<String, dynamic> toMap() => {'id': id, 'wallet_id': walletId, 'to_wallet_id': toWalletId, 'pocket_id': pocketId, 'category_id': categoryId, 'type': type, 'amount': amount, 'admin_fee': adminFee, 'note': note, 'date': date, 'updated_at': updatedAt, 'is_deleted': isDeleted ? 1 : 0};
  factory TransactionItem.fromMap(Map<String, dynamic> m) => TransactionItem(id: m['id'], walletId: m['wallet_id'], toWalletId: m['to_wallet_id'], pocketId: m['pocket_id'], categoryId: m['category_id'], type: m['type'], amount: (m['amount'] as num).toDouble(), adminFee: ((m['admin_fee'] ?? 0) as num).toDouble(), note: m['note'] ?? '', date: m['date'], updatedAt: m['updated_at'], isDeleted: (m['is_deleted'] ?? 0) == 1);
}

class SavingsGoal {
  final String id, name, deadline, updatedAt;
  final double targetAmount, savedAmount;
  final bool isDeleted;

  SavingsGoal({required this.id, required this.name, required this.targetAmount, this.savedAmount = 0, required this.deadline, required this.updatedAt, this.isDeleted = false});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'target_amount': targetAmount, 'saved_amount': savedAmount, 'deadline': deadline, 'updated_at': updatedAt, 'is_deleted': isDeleted ? 1 : 0};
  factory SavingsGoal.fromMap(Map<String, dynamic> m) => SavingsGoal(id: m['id'], name: m['name'], targetAmount: (m['target_amount'] as num).toDouble(), savedAmount: ((m['saved_amount'] ?? 0) as num).toDouble(), deadline: m['deadline'] ?? '', updatedAt: m['updated_at'], isDeleted: (m['is_deleted'] ?? 0) == 1);
}

class DebtItem {
  final String id, personOrName, kind, dueDate, note, updatedAt;
  final double totalAmount, paidAmount;
  final bool isDeleted;

  DebtItem({required this.id, required this.personOrName, required this.kind, required this.totalAmount, this.paidAmount = 0, required this.dueDate, this.note = '', required this.updatedAt, this.isDeleted = false});

  double get remaining => (totalAmount - paidAmount).clamp(0, totalAmount);
  Map<String, dynamic> toMap() => {'id': id, 'person_or_name': personOrName, 'kind': kind, 'total_amount': totalAmount, 'paid_amount': paidAmount, 'due_date': dueDate, 'note': note, 'updated_at': updatedAt, 'is_deleted': isDeleted ? 1 : 0};
  factory DebtItem.fromMap(Map<String, dynamic> m) => DebtItem(id: m['id'], personOrName: m['person_or_name'], kind: m['kind'], totalAmount: (m['total_amount'] as num).toDouble(), paidAmount: ((m['paid_amount'] ?? 0) as num).toDouble(), dueDate: m['due_date'] ?? '', note: m['note'] ?? '', updatedAt: m['updated_at'], isDeleted: (m['is_deleted'] ?? 0) == 1);
}

class GoldHolding {
  final String id, label, updatedAt;
  final double grams, buyPricePerGram, currentPricePerGram;
  final bool isDeleted;

  GoldHolding({required this.id, required this.label, required this.grams, required this.buyPricePerGram, required this.currentPricePerGram, required this.updatedAt, this.isDeleted = false});

  double get currentValue => grams * currentPricePerGram;
  double get unrealizedProfit => (currentPricePerGram - buyPricePerGram) * grams;
  Map<String, dynamic> toMap() => {'id': id, 'label': label, 'grams': grams, 'buy_price_per_gram': buyPricePerGram, 'current_price_per_gram': currentPricePerGram, 'updated_at': updatedAt, 'is_deleted': isDeleted ? 1 : 0};
  factory GoldHolding.fromMap(Map<String, dynamic> m) => GoldHolding(id: m['id'], label: m['label'], grams: (m['grams'] as num).toDouble(), buyPricePerGram: (m['buy_price_per_gram'] as num).toDouble(), currentPricePerGram: (m['current_price_per_gram'] as num).toDouble(), updatedAt: m['updated_at'], isDeleted: (m['is_deleted'] ?? 0) == 1);
}

class RecurringRule {
  final String id, title, type, walletId, nextDueDate, updatedAt;
  final String? categoryId;
  final double amount;
  final int intervalDays;
  final bool isActive, isDeleted;

  RecurringRule({required this.id, required this.title, required this.type, required this.walletId, this.categoryId, required this.amount, this.intervalDays = 30, required this.nextDueDate, this.isActive = true, required this.updatedAt, this.isDeleted = false});

  Map<String, dynamic> toMap() => {'id': id, 'title': title, 'type': type, 'wallet_id': walletId, 'category_id': categoryId, 'amount': amount, 'interval_days': intervalDays, 'next_due_date': nextDueDate, 'is_active': isActive ? 1 : 0, 'updated_at': updatedAt, 'is_deleted': isDeleted ? 1 : 0};
  factory RecurringRule.fromMap(Map<String, dynamic> m) => RecurringRule(id: m['id'], title: m['title'], type: m['type'], walletId: m['wallet_id'], categoryId: m['category_id'], amount: (m['amount'] as num).toDouble(), intervalDays: (m['interval_days'] ?? 30) as int, nextDueDate: m['next_due_date'], isActive: (m['is_active'] ?? 1) == 1, updatedAt: m['updated_at'], isDeleted: (m['is_deleted'] ?? 0) == 1);
}
