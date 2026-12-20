import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/wallet_provider.dart';
import '../services/app_settings_service.dart';
import '../services/rate_service.dart';
import '../services/transaction_service.dart';
import '../utils/money.dart';
import '../utils/money_format.dart';
import 'add_transaction_screen.dart';
import 'exchange_screen.dart';
import 'wallet_form_screen.dart';
import '../models/transaction.dart';
import '../models/wallet.dart';

// Displays live details and edit/delete actions for one wallet.
class WalletDetailsScreen extends StatefulWidget {
  const WalletDetailsScreen({super.key, required this.walletId});

  final String walletId;

  @override
  State<WalletDetailsScreen> createState() => _WalletDetailsScreenState();
}

class _WalletDetailsScreenState extends State<WalletDetailsScreen> {
  final _transactionService = TransactionService();
  late Stream<List<PeraTransaction>> _transactionsStream;

  @override
  void initState() {
    super.initState();
    _transactionsStream = _transactionService.watchTransactionsForWallet(widget.walletId);
  }

  void _retryTransactions() {
    setState(() {
      _transactionsStream = _transactionService.watchTransactionsForWallet(widget.walletId);
    });
  }

  Future<double?> _homeEquivalent(String code, double balance) async {
    final home = await AppSettingsService().getHomeCurrency();
    if (code == home) return roundMoney(balance);
    final rate = await RateService().getCachedRate(code, home);
    return rate == null ? null : roundMoney(balance * rate);
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete wallet?'),
        content: const Text('This wallet will be permanently removed.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _delete(BuildContext context) async {
    if (!await _confirmDelete(context) || !context.mounted) return;
    final provider = context.read<WalletProvider>();
    final deleted = await provider.deleteWallet(widget.walletId);
    if (!context.mounted) return;

    if (deleted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Wallet deleted.')));
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(provider.errorMessage!)));
    }
  }

  (double, String) _signedAmount(PeraTransaction transaction, String walletCurrency) {
    final isSource = transaction.walletId == widget.walletId;
    final isDestination = transaction.toWalletId == widget.walletId;

    if (isDestination) {
      return (roundMoney(transaction.toAmount ?? transaction.amount), walletCurrency);
    }
    if (isSource) {
      if (transaction.type == 'cashIn') {
        return (roundMoney(transaction.amount), walletCurrency);
      }
      return (-roundMoney(transaction.amount), walletCurrency);
    }
    return (0, walletCurrency);
  }

  String _transactionError(Object error) {
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'You do not have permission to view these transactions.';
      }
      if (error.code == 'unavailable' || error.code == 'network-request-failed') {
        return 'No connection. Check your internet and retry.';
      }
      if (error.code == 'not-found') {
        return 'Wallet transactions could not be found.';
      }
    }
    return 'Could not load wallet transactions.';
  }

  Widget _transactionsSection(Wallet wallet) {
    return StreamBuilder<List<PeraTransaction>>(
      stream: _transactionsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                Text(_transactionError(snapshot.error!), style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _retryTransactions,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ]),
            ),
          );
        }

        final transactions = snapshot.data ?? <PeraTransaction>[];
        if (transactions.isEmpty) {
          return const Card(
            child: ListTile(
              leading: Icon(Icons.receipt_long_outlined),
              title: Text('No transactions yet'),
              subtitle: Text('Transactions for this wallet will appear here.'),
            ),
          );
        }

        return Column(
          children: transactions.map((transaction) {
            final signed = _signedAmount(transaction, wallet.currencyCode);
            final amount = signed.$1;
            final isPositive = amount >= 0;
            final icon = isPositive
                ? Icons.arrow_downward
                : transaction.type == 'exchange'
                    ? Icons.swap_horiz
                    : Icons.arrow_upward;

            return Card(
              elevation: 0,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  child: Icon(icon, size: 20),
                ),
                title: Text(transaction.category),
                subtitle: Text(transaction.note.isEmpty
                    ? transaction.currencyCode
                    : transaction.note),
                trailing: Text(
                  '${isPositive ? '+' : '-'}${signed.$2} ${formatMoney(amount.abs())}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isPositive ? Colors.green : Colors.black,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WalletProvider>();
    final matches = provider.wallets.where((wallet) => wallet.id == widget.walletId);

    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Wallet details')),
        body: const Center(child: Text('Wallet not found')),
      );
    }

    final wallet = matches.first;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wallet details'),
        actions: <Widget>[
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'rename') {
                await Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => WalletFormScreen(wallet: wallet),
                ));
              } else if (value == 'delete') {
                await _delete(context);
              }
            },
            itemBuilder: (_) => const <PopupMenuEntry<String>>[
              PopupMenuItem(value: 'rename', child: Text('Rename wallet')),
              PopupMenuItem(value: 'delete', child: Text('Delete wallet')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Card(
            elevation: 0,
            color: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
                Text(wallet.currencyCode, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 12),
                Text(
                  '${wallet.currencyCode} ${formatMoney(wallet.balance)}',
                  style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(wallet.name, style: const TextStyle(color: Colors.white, fontSize: 18)),
                const SizedBox(height: 12),
                FutureBuilder<double?>(
                  future: _homeEquivalent(wallet.currencyCode, wallet.balance),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2));
                    }
                    if (snapshot.data == null) return const Text('Home value unavailable', style: TextStyle(color: Colors.white70));
                    return Text(
                      'Home value: ${formatMoney(snapshot.data!)}',
                      style: const TextStyle(color: Colors.white70),
                    );
                  },
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => AddTransactionScreen(
                    initialType: 'cashIn',
                    initialWalletId: wallet.id,
                  ),
                )),
                child: const Text('Cash In'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => AddTransactionScreen(
                    initialType: 'cashOut',
                    initialWalletId: wallet.id,
                  ),
                )),
                child: const Text('Cash Out'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ExchangeScreen(initialSourceWalletId: wallet.id))),
                child: const Text('Exchange'),
              ),
            ),
          ]),
          const SizedBox(height: 20),
          Text("Wallet transactions", style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _transactionsSection(wallet),
          const SizedBox(height: 12),
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('Created'), subtitle: Text(wallet.createdAt.toLocal().toString())),
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('Last updated'), subtitle: Text(wallet.updatedAt.toLocal().toString())),
        ],
      ),
    );
  }
}
