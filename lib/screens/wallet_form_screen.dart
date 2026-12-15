import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/wallet.dart';
import '../providers/wallet_provider.dart';
import '../utils/validators.dart';

// This form handles both wallet creation and editing.
class WalletFormScreen extends StatefulWidget {
  const WalletFormScreen({super.key, this.wallet});

  final Wallet? wallet;

  @override
  State<WalletFormScreen> createState() => _WalletFormScreenState();
}

class _WalletFormScreenState extends State<WalletFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  String? _selectedCurrency;

  bool get _isEditing => widget.wallet != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController.text = widget.wallet!.name;
      _balanceController.text = widget.wallet!.balance.toStringAsFixed(2);
      _selectedCurrency = widget.wallet!.currencyCode;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final provider = context.read<WalletProvider>();
    final balance = WalletValidators.parseBalance(_balanceController.text);

    final saved = _isEditing
        ? await provider.updateWallet(widget.wallet!.copyWith(
            name: _nameController.text.trim(),
            balance: balance,
            updatedAt: DateTime.now(),
          ))
        : await provider.createWallet(
            name: _nameController.text.trim(),
            currencyCode: _selectedCurrency!,
            balance: balance,
          );

    if (!mounted) return;
    if (saved) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger.showSnackBar(SnackBar(
        content: Text(_isEditing ? 'Wallet updated.' : 'Wallet created.'),
      ));
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WalletProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit wallet' : 'Add wallet')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Wallet name', hintText: 'e.g. Travel Fund',
                border: OutlineInputBorder()),
              validator: WalletValidators.validateName,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedCurrency,
              decoration: const InputDecoration(labelText: 'Currency', border: OutlineInputBorder()),
              items: supportedCurrencies
                  .map((currency) => DropdownMenuItem<String>(value: currency, child: Text(currency)))
                  .toList(),
              onChanged: _isEditing ? null : (value) => setState(() => _selectedCurrency = value),
              validator: WalletValidators.validateCurrency,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Initial balance', border: OutlineInputBorder()),
              validator: WalletValidators.validateBalance,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: provider.isSaving ? null : _save,
              child: provider.isSaving
                  ? const SizedBox(height: 20, width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_isEditing ? 'Save changes' : 'Add wallet'),
            ),
          ]),
        ),
      ),
    );
  }
}
