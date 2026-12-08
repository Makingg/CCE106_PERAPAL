import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/app_settings_service.dart';
import '../services/rate_service.dart';
import '../utils/money.dart';
import '../utils/validators.dart';

// Reports combines cash-out category totals and currency time-series charts.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _rateService = RateService();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String _pairBase = 'USD';
  String _pairTarget = 'PHP';
  String _range = '1M';
  Map<DateTime, double> _trend = <DateTime, double>{};
  bool _loadingTrend = false;
  String? _homeCurrency;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadHomeCurrency();
      _loadTrend();
    });
  }

  Future<void> _loadHomeCurrency() async {
    try {
      _homeCurrency = await AppSettingsService().getHomeCurrency();
      if (mounted) setState(() {});
    } catch (_) {
      _homeCurrency = 'PHP';
      if (mounted) setState(() {});
    }
  }

  Future<void> _loadTrend() async {
    setState(() => _loadingTrend = true);
    final now = DateTime.now();
    final days = _range == '7D' ? 7 : _range == '3M' ? 90 : 30;
    try {
      final trend = await _rateService.fetchTimeSeries(
        _pairBase,
        _pairTarget,
        RateDateRange(now.subtract(Duration(days: days)), now),
      );
      if (mounted) setState(() => _trend = trend);
    } catch (_) {
      if (mounted) setState(() => _trend = <DateTime, double>{});
    } finally {
      if (mounted) setState(() => _loadingTrend = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<TransactionProvider, WalletProvider>(
      builder: (context, transactions, wallets, child) {
        final monthTransactions = transactions.transactions.where((transaction) {
          return transaction.type == 'cashOut' &&
              transaction.date.year == _month.year &&
              transaction.date.month == _month.month;
        }).toList();

        final categories = <String, double>{};
        for (final transaction in monthTransactions) {
          categories.update(transaction.category, (value) => roundMoney(value + transaction.amount),
              ifAbsent: () => roundMoney(transaction.amount));
        }

        final sortedCategories = categories.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        final monthOptions = List<DateTime>.generate(12, (index) {
          final now = DateTime.now();
          return DateTime(now.year, now.month - index, 1);
        });

        final trendEntries = _trend.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));

        return Scaffold(
          appBar: AppBar(title: const Text('Reports')),
          body: transactions.isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadTrend,
                  child: ListView(padding: const EdgeInsets.all(16), children: <Widget>[
                    DropdownButtonFormField<DateTime>(
                      initialValue: _month,
                      decoration: const InputDecoration(labelText: 'Month', border: OutlineInputBorder()),
                      items: monthOptions.map((month) => DropdownMenuItem(
                        value: month,
                        child: Text(DateFormat.yMMM().format(month)),
                      )).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _month = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    Text('Cash-out by category (${_homeCurrency ?? 'PHP'})', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 260,
                      child: sortedCategories.isEmpty
                          ? const Center(child: Text('No cash-out data for this month'))
                          : BarChart(
                              BarChartData(
                                titlesData: const FlTitlesData(show: false),
                                borderData: FlBorderData(show: false),
                                barGroups: List.generate(sortedCategories.length, (index) {
                                  return BarChartGroupData(
                                    x: index,
                                    barRods: <BarChartRodData>[
                                      BarChartRodData(
                                        toY: sortedCategories[index].value,
                                        color: Colors.black,
                                        width: 20,
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                    ),
                    const SizedBox(height: 24),
                    Text('Currency trend', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _pairBase,
                      decoration: const InputDecoration(labelText: 'Base currency', border: OutlineInputBorder()),
                      items: supportedCurrencies.map((code) => DropdownMenuItem(value: code, child: Text(code))).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _pairBase = value);
                          _loadTrend();
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _pairTarget,
                      decoration: const InputDecoration(labelText: 'Target currency', border: OutlineInputBorder()),
                      items: supportedCurrencies.map((code) => DropdownMenuItem(value: code, child: Text(code))).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _pairTarget = value);
                          _loadTrend();
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const <ButtonSegment<String>>[
                        ButtonSegment(value: '7D', label: Text('7D')),
                        ButtonSegment(value: '1M', label: Text('1M')),
                        ButtonSegment(value: '3M', label: Text('3M')),
                      ],
                      selected: <String>{_range},
                      onSelectionChanged: (selection) {
                        setState(() => _range = selection.first);
                        _loadTrend();
                      },
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 260,
                      child: _loadingTrend
                          ? const Center(child: CircularProgressIndicator())
                          : trendEntries.isEmpty
                              ? const Center(child: Text('Rate trend unavailable'))
                              : LineChart(
                                  LineChartData(
                                    titlesData: const FlTitlesData(show: false),
                                    borderData: FlBorderData(show: false),
                                    lineBarsData: <LineChartBarData>[
                                      LineChartBarData(
                                        spots: List.generate(
                                          trendEntries.length,
                                          (index) => FlSpot(
                                            index.toDouble(),
                                            trendEntries[index].value,
                                          ),
                                        ),
                                        isCurved: true,
                                        color: Colors.black,
                                        barWidth: 3,
                                        dotData: const FlDotData(show: false),
                                      ),
                                    ],
                                  ),
                                ),
                    ),
                  ]),
                ),
        );
      },
    );
  }
}
