import 'package:hive/hive.dart';

import '../models/expense.dart';

class ExpenseRepository {
  Box<Expense> _getBox() => Hive.box<Expense>('expenses');

  Future<void> add(Expense expense) async {
    await _getBox().add(expense);
  }

  List<Expense> getAll() {
    final expenses = _getBox().values.toList();
    expenses.sort((a, b) => b.date.compareTo(a.date));
    return expenses;
  }

  Future<void> update(Expense expense) async {
    await expense.save();
  }

  Future<void> delete(Expense expense) async {
    await expense.delete();
  }

  Map<String, double> getExpensesByCategory() {
    final expenses = getAll();
    final categoryMap = <String, double>{};

    for (final expense in expenses) {
      categoryMap[expense.category] =
          (categoryMap[expense.category] ?? 0) + expense.amount;
    }

    return categoryMap;
  }

  double getTotalExpenses() {
    return getAll().fold(0.0, (sum, expense) => sum + expense.amount);
  }

  List<Expense> getExpensesForPeriod(DateTime start, DateTime end) {
    return getAll()
        .where(
          (expense) =>
              !expense.date.isBefore(start) && !expense.date.isAfter(end),
        )
        .toList();
  }

  double getTotalForPeriod(DateTime start, DateTime end) {
    final expenses = getExpensesForPeriod(start, end);
    return expenses.fold(0.0, (sum, expense) => sum + expense.amount);
  }

  Expense? getBiggestExpense() {
    final expenses = getAll();
    if (expenses.isEmpty) return null;

    Expense biggest = expenses.first;
    for (final expense in expenses) {
      if (expense.amount > biggest.amount) {
        biggest = expense;
      }
    }
    return biggest;
  }

  double getAverageExpense() {
    final expenses = getAll();
    if (expenses.isEmpty) return 0.0;

    return getTotalExpenses() / expenses.length;
  }
}
