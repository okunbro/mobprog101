import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../models/expense.dart';
import '../repositories/expense_repository.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  static const List<String> categories = [
    'Їжа',
    'Транспорт',
    'Розваги',
    'Покупки',
    'Інше',
  ];

  Color _categoryColor(String category) {
    switch (category) {
      case 'Їжа':
        return Colors.green;
      case 'Транспорт':
        return Colors.blue;
      case 'Розваги':
        return Colors.purple;
      case 'Покупки':
        return Colors.orange;
      case 'Інше':
        return Colors.grey;
      default:
        return Colors.teal;
    }
  }

  String _formatCurrency(double value) {
    final formatter = NumberFormat.currency(
      locale: 'uk_UA',
      symbol: '₴',
      decimalDigits: 2,
    );
    return formatter.format(value);
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd.MM.yyyy').format(date);
  }

  Future<void> _showExpenseDialog(
    BuildContext context, {
    Expense? expense,
  }) async {
    final titleController = TextEditingController(text: expense?.title ?? '');
    final amountController = TextEditingController(
      text: expense != null ? expense.amount.toStringAsFixed(2) : '',
    );
    final descriptionController = TextEditingController(
      text: expense?.description ?? '',
    );

    String selectedCategory = expense?.category ?? categories.first;
    DateTime selectedDate = expense?.date ?? DateTime.now();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(expense == null ? 'Додати витрату' : 'Редагувати витрату'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Назва',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Сума',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Категорія',
                        border: OutlineInputBorder(),
                      ),
                      items: categories
                          .map(
                            (category) => DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setDialogState(() {
                          selectedCategory = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                          locale: const Locale('uk', 'UA'),
                        );

                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = picked;
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Дата',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(_formatDate(selectedDate)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Опис (необов’язково)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Скасувати'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    final amountText = amountController.text.trim().replaceAll(',', '.');
                    final amount = double.tryParse(amountText);

                    if (title.isEmpty || amount == null || amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Введіть коректну назву та суму'),
                        ),
                      );
                      return;
                    }

                    if (expense == null) {
                      final newExpense = Expense(
                        title: title,
                        amount: amount,
                        category: selectedCategory,
                        date: selectedDate,
                        description: descriptionController.text.trim().isEmpty
                            ? null
                            : descriptionController.text.trim(),
                      );

                      await ExpenseRepository().add(newExpense);
                    } else {
                      expense.title = title;
                      expense.amount = amount;
                      expense.category = selectedCategory;
                      expense.date = selectedDate;
                      expense.description =
                          descriptionController.text.trim().isEmpty
                              ? null
                              : descriptionController.text.trim();

                      await ExpenseRepository().update(expense);
                    }

                    if (context.mounted) {
                      Navigator.pop(dialogContext);
                    }
                  },
                  child: Text(expense == null ? 'Додати' : 'Зберегти'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteExpense(BuildContext context, Expense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Видалити витрату'),
          content: Text('Видалити "${expense.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Скасувати'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Видалити'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await ExpenseRepository().delete(expense);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Витрату видалено')),
        );
      }
    }
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChart(Map<String, double> categoryMap) {
    if (categoryMap.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Немає даних для діаграми'),
        ),
      );
    }

    final maxValue = categoryMap.values.reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Діаграма витрат за категоріями',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...categoryMap.entries.map((entry) {
              final percent = maxValue == 0 ? 0.0 : entry.value / maxValue;

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(entry.key)),
                        Text(_formatCurrency(entry.value)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return Container(
                          height: 16,
                          width: constraints.maxWidth,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: constraints.maxWidth * percent,
                              decoration: BoxDecoration(
                                color: _categoryColor(entry.key),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalytics(List<Expense> expenses) {
    final repository = ExpenseRepository();

    final total = repository.getTotalExpenses();

    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final weekEnd = DateTime(now.year, now.month, now.day, 23, 59, 59)
        .add(Duration(days: 6 - (now.weekday - 1)));

    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

    final weekTotal = repository.getTotalForPeriod(weekStart, weekEnd);
    final monthTotal = repository.getTotalForPeriod(monthStart, monthEnd);
    final average = repository.getAverageExpense();
    final biggest = repository.getBiggestExpense();
    final categoryMap = repository.getExpensesByCategory();

    return Column(
      children: [
        _buildStatCard(
          icon: Icons.account_balance_wallet,
          title: 'Загальна сума витрат',
          value: _formatCurrency(total),
        ),
        _buildStatCard(
          icon: Icons.date_range,
          title: 'Витрати за тиждень',
          value: _formatCurrency(weekTotal),
        ),
        _buildStatCard(
          icon: Icons.calendar_month,
          title: 'Витрати за місяць',
          value: _formatCurrency(monthTotal),
        ),
        _buildStatCard(
          icon: Icons.analytics,
          title: 'Середня сума витрати',
          value: _formatCurrency(average),
        ),
        _buildStatCard(
          icon: Icons.trending_up,
          title: 'Найбільша витрата',
          value: biggest == null
              ? 'Немає даних'
              : '${biggest.title} — ${_formatCurrency(biggest.amount)}',
        ),
        _buildCategoryChart(categoryMap),
      ],
    );
  }

  Widget _buildExpenseList(BuildContext context, List<Expense> expenses) {
    if (expenses.isEmpty) {
      return const Center(
        child: Text('Поки що немає жодної витрати'),
      );
    }

    return ListView.builder(
      itemCount: expenses.length,
      itemBuilder: (context, index) {
        final expense = expenses[index];

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            onTap: () => _showExpenseDialog(context, expense: expense),
            onLongPress: () => _deleteExpense(context, expense),
            leading: CircleAvatar(
              backgroundColor: _categoryColor(expense.category),
              child: const Icon(Icons.payments, color: Colors.white),
            ),
            title: Text(expense.title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${expense.category} • ${_formatDate(expense.date)}'),
                if (expense.description != null && expense.description!.isNotEmpty)
                  Text(expense.description!),
              ],
            ),
            trailing: Text(
              _formatCurrency(expense.amount),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final box = Hive.box<Expense>('expenses');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Журнал витрат'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showExpenseDialog(context),
        child: const Icon(Icons.add),
      ),
      body: ValueListenableBuilder(
        valueListenable: box.listenable(),
        builder: (context, Box<Expense> box, _) {
          final expenses = ExpenseRepository().getAll();

          return RefreshIndicator(
            onRefresh: () async {},
            child: ListView(
              padding: const EdgeInsets.only(bottom: 80),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: _buildAnalytics(expenses),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    'Список витрат',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(
                  height: 400,
                  child: _buildExpenseList(context, expenses),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Підказка: натисни на витрату, щоб редагувати. Утримуй, щоб видалити.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
