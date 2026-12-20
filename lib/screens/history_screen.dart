import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/transaction.dart';
import '../providers/transaction_provider.dart';
import '../providers/wallet_provider.dart';
import '../utils/money_format.dart';
import 'add_transaction_screen.dart';

// History supports search, filtering, date ranges, grouping, delete/undo, and editing.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.initialExchangeFilter = false, this.onHomePressed});

  final bool initialExchangeFilter;
  final VoidCallback? onHomePressed;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  String _filter = 'All';
  DateTimeRange? _dateRange;

  @override
  void initState() {
    super.initState();
    if (widget.initialExchangeFilter) _filter = 'Exchange';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _dateRange,
    );
    if (range != null) setState(() => _dateRange = range);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<TransactionProvider, WalletProvider>(
      builder: (context, transactions, wallets, child) {
        if (transactions.isLoading) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (transactions.errorMessage != null) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('History'),
              leading: IconButton(
                tooltip: widget.onHomePressed != null ? 'Home' : 'Back',
                icon: Icon(widget.onHomePressed != null ? Icons.home_outlined : Icons.arrow_back),
                onPressed: widget.onHomePressed ??
                    (Navigator.of(context).canPop() ? () => Navigator.of(context).pop() : null),
              ),
            ),
            body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
              const Icon(Icons.cloud_off_outlined, size: 48),
              const SizedBox(height: 12),
              Text(transactions.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: transactions.retry, child: const Text('Retry')),
            ])),
          );
        }

        final search = _searchController.text.trim().toLowerCase();
        var items = transactions.transactions.where((transaction) {
          final walletMatches = wallets.wallets.where((wallet) => wallet.id == transaction.walletId).toList();
          final walletName = walletMatches.isEmpty ? '' : walletMatches.first.name;
          final text = '${transaction.note} ${transaction.category} $walletName'.toLowerCase();
          if (search.isNotEmpty && !text.contains(search)) return false;

          if (_filter == 'In' && transaction.type != 'cashIn') return false;
          if (_filter == 'Out' && transaction.type != 'cashOut') return false;
          if (_filter == 'Transfer' && transaction.type != 'transfer') return false;
          if (_filter == 'Exchange' && transaction.type != 'exchange') return false;
          if (_filter == 'Wallets' &&
              transaction.type != 'walletCreated' &&
              transaction.type != 'walletDeleted') {
            return false;
          }

          if (_dateRange != null) {
            final start = DateTime(_dateRange!.start.year, _dateRange!.start.month, _dateRange!.start.day);
            final end = DateTime(_dateRange!.end.year, _dateRange!.end.month, _dateRange!.end.day, 23, 59, 59);
            if (transaction.date.isBefore(start) || transaction.date.isAfter(end)) return false;
          }
          return true;
        }).toList();

        final groups = <String, List<PeraTransaction>>{};
        for (final transaction in items) {
          final key = DateFormat.yMMMd().format(transaction.date);
          groups.putIfAbsent(key, () => <PeraTransaction>[]).add(transaction);
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('History'),
            leading: IconButton(
              tooltip: widget.onHomePressed != null ? 'Home' : 'Back',
              icon: Icon(widget.onHomePressed != null ? Icons.home_outlined : Icons.arrow_back),
              onPressed: widget.onHomePressed ??
                  (Navigator.of(context).canPop() ? () => Navigator.of(context).pop() : null),
            ),
          ),
          floatingActionButton: FloatingActionButton(
            tooltip: 'Add transaction',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const AddTransactionScreen())),
            child: const Icon(Icons.add),
          ),
          body: Column(children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search note, category, or wallet',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: <Widget>[
                for (final label in const <String>[
                  'All', 'In', 'Out', 'Transfer', 'Exchange', 'Wallets'
                ])
                  Padding(padding: const EdgeInsets.only(right: 8), child: FilterChip(
                    label: Text(label),
                    selected: _filter == label,
                    onSelected: (_) => setState(() => _filter = label),
                  )),
                ActionChip(
                  label: Text(_dateRange == null
                      ? 'Date'
                      : '${DateFormat.MMMd().format(_dateRange!.start)} - ${DateFormat.MMMd().format(_dateRange!.end)}'),
                  avatar: const Icon(Icons.calendar_today_outlined),
                  onPressed: _pickRange,
                ),
              ]),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                      Icon(Icons.receipt_long_outlined, size: 56),
                      SizedBox(height: 12),
                      Text('No transactions yet'),
                    ]))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      children: groups.entries.expand((entry) {
                        final header = Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 8),
                          child: Text(entry.key, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        );
                        final cards = entry.value.map((transaction) {
                          final walletMatches = wallets.wallets.where((wallet) => wallet.id == transaction.walletId).toList();
                          final walletName = walletMatches.isEmpty ? transaction.currencyCode : walletMatches.first.name;
                          final isIn = transaction.type == 'cashIn';
                          final isTransfer = transaction.type == 'transfer';
                          final isWalletCreated = transaction.type == 'walletCreated';
                          final isWalletDeleted = transaction.type == 'walletDeleted';
                          final isWalletActivity = isWalletCreated || isWalletDeleted;
                          final destinationMatches = wallets.wallets
                              .where((wallet) => wallet.id == transaction.toWalletId)
                              .toList();
                          final destinationName = destinationMatches.isEmpty
                              ? transaction.currencyCode
                              : destinationMatches.first.name;
                          final title = isWalletCreated
                              ? 'Wallet created'
                              : isWalletDeleted
                                  ? 'Wallet deleted'
                                  : isTransfer
                                      ? 'Transfer'
                                      : transaction.category;
                          final subtitle = isWalletActivity
                              ? transaction.note
                              : isTransfer
                                  ? '${walletName} → $destinationName${transaction.note.isEmpty ? '' : ' • ${transaction.note}'}'
                                  : transaction.note.isEmpty
                                      ? walletName
                                      : transaction.note;
                          final leadingIcon = isWalletActivity
                              ? Icons.account_balance_wallet_outlined
                              : isTransfer
                                  ? Icons.swap_horiz
                                  : isIn
                                      ? Icons.arrow_downward
                                      : Icons.arrow_upward;

                          final card = Card(
                            elevation: 0,
                            child: ListTile(
                              onTap: isWalletActivity
                                  ? null
                                  : () => Navigator.of(context).push(MaterialPageRoute<void>(
                                        builder: (_) => AddTransactionScreen(transaction: transaction),
                                      )),
                              leading: CircleAvatar(child: Icon(leadingIcon)),
                              title: Text(title),
                              subtitle: Text(subtitle),
                              trailing: Text(
                                isWalletActivity
                                    ? (isWalletCreated ? 'Created' : 'Deleted')
                                    : '${isIn ? '+' : '-'}${transaction.currencyCode} ${formatMoney(transaction.amount)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: isIn ? Colors.green : Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ),
                          );
                          if (isWalletActivity) return card;

                          return Dismissible(
                            key: ValueKey<String>(transaction.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              color: Colors.red,
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            onDismissed: (_) async {
                              final messenger = ScaffoldMessenger.of(context);
                              final deleted = await transactions.delete(transaction);
                              if (!mounted) return;
                              if (deleted) {
                                messenger.showSnackBar(SnackBar(
                                  content: const Text('Transaction deleted'),
                                  action: SnackBarAction(
                                    label: 'Undo',
                                    onPressed: () => transactions.add(transaction),
                                  ),
                                ));
                              } else if (transactions.errorMessage != null) {
                                messenger.showSnackBar(SnackBar(content: Text(transactions.errorMessage!)));
                              }
                            },
                            child: card,
                          );
                        });
                        return <Widget>[header, ...cards];
                      }).toList(),
                    ),
            ),
          ]),
        );
      },
    );
  }
}
