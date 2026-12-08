import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_lock_provider.dart';
import '../utils/validators.dart';

// First-time setup creates the PeraPal PIN and home-currency preference.
class FirstTimeSetupScreen extends StatefulWidget {
  const FirstTimeSetupScreen({super.key});

  @override
  State<FirstTimeSetupScreen> createState() => _FirstTimeSetupScreenState();
}

class _FirstTimeSetupScreenState extends State<FirstTimeSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  String _homeCurrency = 'PHP';
  bool _enableBiometric = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final provider = context.read<AppLockProvider>();
    final success = await provider.completeSetup(
      pin: _pinController.text,
      enableBiometric: _enableBiometric,
      homeCurrency: _homeCurrency,
    );

    if (!mounted) return;
    if (!success && provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppLockProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('PeraPal Setup')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Icon(Icons.account_balance_wallet_outlined, size: 72),
                const SizedBox(height: 12),
                Text(
                  'Welcome to PeraPal',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 32),
                DropdownButtonFormField<String>(
                  initialValue: _homeCurrency,
                  decoration: const InputDecoration(
                    labelText: 'Home currency',
                    border: OutlineInputBorder(),
                  ),
                  items: supportedCurrencies
                      .map((code) => DropdownMenuItem(value: code, child: Text(code)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _homeCurrency = value);
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _pinController,
                  obscureText: true,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '4-digit PIN',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || !RegExp(r'^\d{4}$').hasMatch(value)) {
                      return 'Enter exactly 4 digits.';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _confirmController,
                  obscureText: true,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Confirm PIN',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value != _pinController.text) return 'PINs do not match.';
                    return null;
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable biometric unlock'),
                  value: _enableBiometric,
                  onChanged: (value) => setState(() => _enableBiometric = value),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: provider.isSaving ? null : _submit,
                  child: provider.isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Get Started'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
