import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/dashboard_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/wallet_provider.dart';
import '../utils/money_format.dart';
import 'add_transaction_screen.dart';
import 'convert_screen.dart';
import 'exchange_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'wallet_details_screen.dart';
import 'wallet_form_screen.dart';

// Dashboard combines balances, swipeable wallets, and quick actions.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double _total = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().load();
    });
  }

  Future<void> _calculateTotal(DashboardProvider dashboard, WalletProvider wallets) async {
    final total = await dashboard.totalInHomeCurrency(wallets.wallets);
    if (!mounted) return;
    setState(() => _total = total);
  }

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(children: <Widget>[
            CircleAvatar(radius: 22, child: Icon(icon, size: 20)),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<DashboardProvider, WalletProvider, TransactionProvider>(
      builder: (context, dashboard, wallets, transactions, child) {
        final recentTransactions = transactions.transactions
            .where((transaction) =>
                transaction.type != 'walletCreated' &&
                transaction.type != 'walletDeleted')
            .take(3)
            .toList();

        if (dashboard.errorMessage != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(dashboard.errorMessage!)),
            );
          });
        }

        if (!dashboard.isLoading) {
          WidgetsBinding.instance.addPostFrameCallback((_) =>
              _calculateTotal(dashboard, wallets));
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('PeraPal'),
            actions: <Widget>[
              IconButton(
                tooltip: 'Add wallet',
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const WalletFormScreen())),
                icon: const Icon(Icons.add),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen())),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: dashboard.isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: () async {
                    await dashboard.load();
                    await _calculateTotal(dashboard, wallets);
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: <Widget>[
                      Card(
                        elevation: 0,
                        color: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                            Row(children: <Widget>[
                              const Expanded(child: Text('Total balance', style: TextStyle(color: Colors.white70))),
                              IconButton(
                                tooltip: dashboard.balanceHidden ? 'Show balance' : 'Hide balance',
                                onPressed: dashboard.toggleBalanceVisibility,
                                icon: Icon(dashboard.balanceHidden ? Icons.visibility_off : Icons.visibility,
                                    color: Colors.white),
                              ),
                            ]),
                            Text(
                              dashboard.balanceHidden
                                  ? '••••••'
                                  : '${dashboard.homeCurrency} ${formatMoney(_total)}',
                              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                            ),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 180,
                        child: PageView.builder(
                          itemCount: wallets.wallets.length + 1,
                          itemBuilder: (context, index) {
                            if (index == wallets.wallets.length) {
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                child: InkWell(
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                    builder: (_) => const WalletFormScreen())),
                                  child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                                    Icon(Icons.add_circle_outline, size: 40),
                                    SizedBox(height: 8),
                                    Text('+ Add wallet'),
                                  ])),
                                ),
                              );
                            }
                            final wallet = wallets.wallets[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              child: InkWell(
                                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                  builder: (_) => WalletDetailsScreen(walletId: wallet.id))),
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                                    Text(wallet.currencyCode, style: Theme.of(context).textTheme.labelLarge),
                                    const Spacer(),
                                    Text(wallet.name, style: Theme.of(context).textTheme.titleLarge),
                                    const SizedBox(height: 8),
                                    Text('${wallet.currencyCode} ${formatMoney(wallet.balance)}',
                                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                                  ]),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        elevation: 0,
                        child: Row(children: <Widget>[
                          _quickAction(Icons.add, 'Cash In', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AddTransactionScreen(initialType: 'cashIn')))),
                          _quickAction(Icons.remove, 'Cash Out', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AddTransactionScreen(initialType: 'cashOut')))),
                          _quickAction(Icons.swap_horiz, 'Exchange', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ExchangeScreen()))),
                          _quickAction(Icons.currency_exchange, 'Convert', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ConvertScreen()))),
                        ]),
                      ),
                      const SizedBox(height: 16),
                      Row(children: <Widget>[
                        const Expanded(child: Text('Recent transactions', style: TextStyle(fontWeight: FontWeight.w700))),
                        TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => const HistoryScreen())), child: const Text('See all')),
                      ]),
                      if (recentTransactions.isEmpty)
                        const Card(
                          child: ListTile(
                            leading: Icon(Icons.receipt_long_outlined),
                            title: Text('No transactions yet'),
                            subtitle: Text('Your recent activity will appear here.'),
                          ),
                        )
                      else
                        for (final transaction in recentTransactions)
                          Card(
                            elevation: 0,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                                child: Icon(
                                  transaction.type == 'cashIn'
                                      ? Icons.arrow_downward
                                      : transaction.type == 'exchange'
                                          ? Icons.swap_horiz
                                          : Icons.arrow_upward,
                                  size: 20,
                                ),
                              ),
                              title: Text(transaction.category),
                              subtitle: Text(transaction.note.isEmpty
                                  ? transaction.currencyCode
                                  : transaction.note),
                              trailing: Text(
                                '${transaction.type == 'cashIn' ? '+' : '-'}'
                                '${transaction.currencyCode} '
                                '${formatMoney(transaction.amount)}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
