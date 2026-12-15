import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/transaction.dart';
import '../models/wallet.dart';
import '../providers/transaction_provider.dart';
import '../providers/wallet_provider.dart';
import '../utils/money.dart';

// Unified add/edit form for cash-in, cash-out, and same-currency transfers.
class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({
    super.key,
    this.transaction,
    this.initialType = 'cashIn',
    this.initialWalletId,
  });

  final PeraTransaction? transaction;
  final String initialType;
  final String? initialWalletId;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _formatter = NumberFormat('#,##0.00');

  String _type = 'cashIn';
  String? _walletId;
  String? _toWalletId;
  String _category = 'Allowance';
  DateTime _date = DateTime.now();

  bool get isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    if (transaction != null) {
      _type = transaction.type;
      _walletId = transaction.walletId;
      _toWalletId = transaction.toWalletId;
      _category = transaction.category;
      _noteController.text = transaction.note;
      _date = transaction.date;
      _amountController.text = transaction.amount.toStringAsFixed(2);
    } else {
      _type = widget.initialType;
      _walletId = widget.initialWalletId;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<String> get _categories {
    if (_type == 'cashIn') return const <String>['Allowance', 'Salary', 'Gift', 'Other'];
    if (_type == 'cashOut') return const <String>['Food', 'School', 'Bills', 'Other'];
    return const <String>['Transfer', 'Other'];
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final walletProvider = context.read<WalletProvider>();
    final sourceMatches = walletProvider.wallets.where((wallet) => wallet.id == _walletId).toList();
    final sourceWallet = sourceMatches.isEmpty ? null : sourceMatches.first;
    if (sourceWallet == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a wallet.')));
      return;
    }

    final amount = roundMoney(double.parse(_amountController.text.trim()));
    if (_type != 'cashIn' && amount > sourceWallet.balance) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Insufficient wallet balance.')));
      return;
    }

    if (_type == 'transfer') {
      final destinationMatches = walletProvider.wallets.where((wallet) => wallet.id == _toWalletId).toList();
      final destination = destinationMatches.isEmpty ? null : destinationMatches.first;
      if (destination == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a destination wallet.')));
        return;
      }
      if (destination.currencyCode != sourceWallet.currencyCode) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transfer wallets must use the same currency.')));
        return;
      }
    }

    final now = DateTime.now();
    final transaction = PeraTransaction(
      id: widget.transaction?.id ?? '',
      walletId: sourceWallet.id,
      type: _type,
      amount: amount,
      currencyCode: sourceWallet.currencyCode,
      category: _category,
      note: _noteController.text.trim(),
      date: _date,
      createdAt: widget.transaction?.createdAt ?? now,
      toWalletId: _type == 'transfer' ? _toWalletId : null,
      toAmount: _type == 'transfer' ? amount : null,
    );

    final provider = context.read<TransactionProvider>();
    final success = isEditing
        ? await provider.update(widget.transaction!, transaction)
        : await provider.add(transaction);

    if (!mounted) return;
    if (success) {
      final messenger = ScaffoldMessenger.of(context);
      final message = isEditing
          ? 'Transaction updated.'
          : _type == 'transfer'
              ? 'Transfer completed.'
              : 'Transaction saved.';
      Navigator.of(context).pop(true);
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(provider.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletProvider = context.watch<WalletProvider>();
    final provider = context.watch<TransactionProvider>();

    if (_walletId == null && walletProvider.wallets.isNotEmpty) {
      _walletId = walletProvider.wallets.first.id;
    }

    final buildSourceMatches = walletProvider.wallets.where((wallet) => wallet.id == _walletId).toList();
    final sourceWallet = buildSourceMatches.isEmpty ? null : buildSourceMatches.first;
    final sameCurrencyWallets = sourceWallet == null
        ? <Wallet>[]
        : walletProvider.wallets
            .where((wallet) => wallet.id != sourceWallet.id)
            .where((wallet) => wallet.currencyCode == sourceWallet.currencyCode)
            .toList();

    if (!_categories.contains(_category)) _category = _categories.first;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit transaction' : 'Add transaction')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
            SegmentedButton<String>(
              segments: const <ButtonSegment<String>>[
                ButtonSegment(value: 'cashIn', label: Text('Cash In')),
                ButtonSegment(value: 'cashOut', label: Text('Cash Out')),
                ButtonSegment(value: 'transfer', label: Text('Transfer')),
              ],
              selected: <String>{_type},
              onSelectionChanged: (selection) => setState(() {
                _type = selection.first;
                _category = _categories.first;
                _toWalletId = null;
              }),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _walletId,
              decoration: const InputDecoration(labelText: 'Wallet', border: OutlineInputBorder()),
              items: walletProvider.wallets
                  .map((wallet) => DropdownMenuItem(value: wallet.id, child: Text('${wallet.name} (${wallet.currencyCode})')))
                  .toList(),
              onChanged: (value) => setState(() {
                _walletId = value;
                _toWalletId = null;
              }),
              validator: (value) => value == null ? 'Choose a wallet.' : null,
            ),
            if (_type == 'transfer') ...<Widget>[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _toWalletId,
                decoration: const InputDecoration(labelText: 'To wallet', border: OutlineInputBorder()),
                items: sameCurrencyWallets
                    .map((wallet) => DropdownMenuItem<String>(value: wallet.id, child: Text(wallet.name)))
                    .toList(),
                onChanged: (value) => setState(() => _toWalletId = value),
                validator: (value) => value == null ? 'Choose a destination wallet.' : null,
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount', border: OutlineInputBorder()),
              validator: (value) {
                if (!isValidMoneyText(value ?? '') ) return 'Enter a valid amount with up to 2 decimals.';
                if (double.parse(value!) <= 0) return 'Amount must be greater than zero.';
                return null;
              },
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            if (_amountController.text.isNotEmpty)
              Text(_formatter.format(double.tryParse(_amountController.text) ?? 0),
                  style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 16),
            Text('Category', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _categories.map((category) => ChoiceChip(
                label: Text(category),
                selected: _category == category,
                onSelected: (_) => setState(() => _category = category),
              )).toList(),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Note (optional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(DateFormat.yMMMd().format(_date)),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: provider.isSaving ? null : _save,
              child: provider.isSaving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(isEditing ? 'Save changes' : 'Save transaction'),
            ),
          ]),
        ),
      ),
    );
  }
}
