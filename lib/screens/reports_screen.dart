import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import '../services/app_settings_service.dart';
import '../utils/money.dart';
import '../utils/money_format.dart';

// Reports summarizes cash-out totals by category.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String? _homeCurrency;

  @override
  void initState() {
    super.initState();
    AppSettingsService().getHomeCurrency().then((value) {
      if (mounted) setState(() => _homeCurrency = value);
    }).catchError((_) {
      if (mounted) setState(() => _homeCurrency = 'PHP');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, transactions, child) {
        final monthTransactions = transactions.transactions.where((transaction) =>
            transaction.type == 'cashOut' && transaction.date.year == _month.year && transaction.date.month == _month.month);
        final categories = <String, double>{};
        for (final transaction in monthTransactions) {
          categories.update(transaction.category, (value) => roundMoney(value + transaction.amount),
              ifAbsent: () => roundMoney(transaction.amount));
        }
        final sorted = categories.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final months = List<DateTime>.generate(12, (index) {
          final now = DateTime.now();
          return DateTime(now.year, now.month - index, 1);
        });
        final currency = _homeCurrency ?? 'PHP';

        return Scaffold(
          appBar: AppBar(title: const Text('Reports')),
          body: transactions.isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.all(16), children: <Widget>[
                  DropdownButtonFormField<DateTime>(
                    initialValue: _month,
                    decoration: const InputDecoration(labelText: 'Month', border: OutlineInputBorder()),
                    items: months.map((month) => DropdownMenuItem(value: month, child: Text(DateFormat.yMMM().format(month)))).toList(),
                    onChanged: (value) { if (value != null) setState(() => _month = value); },
                  ),
                  const SizedBox(height: 16),
                  Text('Cash-out by category ($currency)', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  if (sorted.isEmpty)
                    const SizedBox(height: 200, child: Center(child: Text('No cash-out data for this month')))
                  else
                    for (final entry in sorted)
                      Card(
                        elevation: 0,
                        child: ListTile(
                          title: Text(entry.key),
                          trailing: Text('$currency ${formatMoney(entry.value)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                ]),
        );
      },
    );
  }
}
