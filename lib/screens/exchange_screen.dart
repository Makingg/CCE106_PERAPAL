import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/wallet.dart';
import '../providers/transaction_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/rate_service.dart';
import '../utils/money.dart';
import 'exchange_success_screen.dart';

// ExchangeScreen debits one wallet and credits a different-currency wallet.
class ExchangeScreen extends StatefulWidget {
  const ExchangeScreen({super.key, this.initialSourceWalletId});

  final String? initialSourceWalletId;

  @override
  State<ExchangeScreen> createState() => _ExchangeScreenState();
}

class _ExchangeScreenState extends State<ExchangeScreen> {
  final _amountController = TextEditingController();
  final _rateService = RateService();
  String? _sourceId;
  String? _destinationId;
  double _rate = 0;
  DateTime? _updatedAt;
  bool _offline = false;
  bool _loadingRate = false;

  @override
  void initState() {
    super.initState();
    _sourceId = widget.initialSourceWalletId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadRate(Wallet source, Wallet destination) async {
    setState(() => _loadingRate = true);
    try {
      _rate = await _rateService.fetchLatestRate(source.currencyCode, destination.currencyCode);
      _updatedAt = await _rateService.getCacheTime(source.currencyCode, destination.currencyCode);
      _offline = false;
    } catch (_) {
      _rate = await _safeCachedRate(source.currencyCode, destination.currencyCode);
      _updatedAt = await _safeCacheTime(source.currencyCode, destination.currencyCode);
      _offline = true;
    } finally {
      if (mounted) setState(() => _loadingRate = false);
    }
  }

  Future<double> _safeCachedRate(String base, String target) async {
    try {
      return await _rateService.getCachedRate(base, target) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<DateTime?> _safeCacheTime(String base, String target) async {
    try {
      return await _rateService.getCacheTime(base, target);
    } catch (_) {
      return null;
    }
  }

  double get _amount => roundMoney(double.tryParse(_amountController.text.trim()) ?? 0);
  double get _received => roundMoney(_amount * _rate);

  Future<void> _review(Wallet source, Wallet destination) async {
    if (_amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter an amount greater than zero.')));
      return;
    }
    if (_amount > source.balance) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Insufficient source balance.')));
      return;
    }
    if (_rate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No exchange rate is available.')));
      return;
    }

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
            Text('Review Exchange', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            ListTile(contentPadding: EdgeInsets.zero, title: const Text('Source'), subtitle: Text('${source.name}: ${source.currencyCode} ${source.balance.toStringAsFixed(2)}')),
            ListTile(contentPadding: EdgeInsets.zero, title: const Text('Amount'), subtitle: Text('${source.currencyCode} ${_amount.toStringAsFixed(2)}')),
            ListTile(contentPadding: EdgeInsets.zero, title: const Text('Rate'), subtitle: Text('1 ${source.currencyCode} = ${_rate.toStringAsFixed(2)} ${destination.currencyCode}')),
            ListTile(contentPadding: EdgeInsets.zero, title: const Text('Receive'), subtitle: Text('${destination.currencyCode} ${_received.toStringAsFixed(2)}')),
            ListTile(contentPadding: EdgeInsets.zero, title: const Text('New source balance'), subtitle: Text('${source.currencyCode} ${(source.balance - _amount).toStringAsFixed(2)}')),
            ListTile(contentPadding: EdgeInsets.zero, title: const Text('New destination balance'), subtitle: Text('${destination.currencyCode} ${(destination.balance + _received).toStringAsFixed(2)}')),
            const SizedBox(height: 12),
            Row(children: <Widget>[
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(sheetContext, false), child: const Text('Cancel'))),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(onPressed: () => Navigator.pop(sheetContext, true), child: const Text('Confirm'))),
            ]),
          ]),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    final provider = context.read<TransactionProvider>();
    final transaction = await provider.exchange(
      sourceWalletId: source.id,
      destinationWalletId: destination.id,
      amount: _amount,
      rate: _rate,
    );

    if (!mounted) return;
    if (transaction != null) {
      await Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => ExchangeSuccessScreen(transaction: transaction)));
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(provider.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<WalletProvider, TransactionProvider>(
      builder: (context, wallets, transactions, child) {
        final available = wallets.wallets;
        if (_sourceId == null && available.isNotEmpty) _sourceId = available.first.id;
        final sourceMatches = available.where((wallet) => wallet.id == _sourceId).toList();
        final source = sourceMatches.isEmpty ? null : sourceMatches.first;

        final destinations = source == null
            ? <Wallet>[]
            : available.where((wallet) => wallet.id != source.id && wallet.currencyCode != source.currencyCode).toList();
        if (_destinationId == null || !destinations.any((wallet) => wallet.id == _destinationId)) {
          _destinationId = destinations.isEmpty ? null : destinations.first.id;
        }
        final destinationMatches = destinations.where((wallet) => wallet.id == _destinationId).toList();
        final destination = destinationMatches.isEmpty ? null : destinationMatches.first;

        if (source != null && destination != null && _rate == 0 && !_loadingRate) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _loadRate(source, destination));
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Exchange')),
          body: wallets.isLoading
              ? const Center(child: CircularProgressIndicator())
              : available.length < 2
                  ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                      Icon(Icons.account_balance_wallet_outlined, size: 56),
                      SizedBox(height: 12),
                      Text('Add two wallets with different currencies to exchange.'),
                    ]))
                  : source == null || destination == null
                      ? const Center(child: Text('Choose source and destination wallets'))
                      : ListView(padding: const EdgeInsets.all(16), children: <Widget>[
                          if (_offline)
                            Card(color: Colors.orange.shade50, child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(_updatedAt == null
                                  ? 'Offline - using cached rate if available'
                                  : 'Offline - using rates from ${DateFormat.yMMMd().format(_updatedAt!)}'),
                            )),
                          DropdownButtonFormField<String>(
                            initialValue: _sourceId,
                            decoration: const InputDecoration(labelText: 'Source wallet', border: OutlineInputBorder()),
                            items: available.map((wallet) => DropdownMenuItem<String>(
                              value: wallet.id,
                              child: Text('${wallet.name} - ${wallet.currencyCode} ${wallet.balance.toStringAsFixed(2)}'),
                            )).toList(),
                            onChanged: (value) {
                              setState(() {
                                _sourceId = value;
                                _destinationId = null;
                                _rate = 0;
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Amount',
                              border: const OutlineInputBorder(),
                              suffixIcon: TextButton(
                                onPressed: () {
                                  _amountController.text = source.balance.toStringAsFixed(2);
                                  setState(() {});
                                },
                                child: const Text('MAX'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Center(child: IconButton.filled(
                            tooltip: 'Swap wallets',
                            onPressed: () {
                              final oldSource = _sourceId;
                              setState(() {
                                _sourceId = _destinationId;
                                _destinationId = oldSource;
                                _rate = 0;
                              });
                            },
                            icon: const Icon(Icons.swap_vert),
                          )),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _destinationId,
                            decoration: const InputDecoration(labelText: 'Destination wallet', border: OutlineInputBorder()),
                            items: destinations.map((wallet) => DropdownMenuItem<String>(
                              value: wallet.id,
                              child: Text('${wallet.name} - ${wallet.currencyCode}'),
                            )).toList(),
                            onChanged: (value) {
                              setState(() {
                                _destinationId = value;
                                _rate = 0;
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                          Card(
                            child: Padding(padding: const EdgeInsets.all(16), child: Column(children: <Widget>[
                              if (_loadingRate)
                                const CircularProgressIndicator()
                              else if (_rate <= 0)
                                const Text('Rate unavailable')
                              else
                                Column(children: <Widget>[
                                  Text('1 ${source.currencyCode} = ${_rate.toStringAsFixed(2)} ${destination.currencyCode}',
                                      style: Theme.of(context).textTheme.titleMedium),
                                  const SizedBox(height: 6),
                                  Text('Receive ${destination.currencyCode} ${_received.toStringAsFixed(2)}'),
                                  if (_updatedAt != null)
                                    Text('Updated ${DateFormat.yMMMd().add_jm().format(_updatedAt!)}'),
                                ]),
                            ])),
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: transactions.isSaving ? null : () => _review(source, destination),
                            child: transactions.isSaving
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Text('Review Exchange'),
                          ),
                        ]),
        );
      },
    );
  }
}
