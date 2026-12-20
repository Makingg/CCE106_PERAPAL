import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/app_lock_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/app_settings_service.dart';
import '../utils/validators.dart';

// Settings manages appearance, PIN, biometrics, export, currency, and data clearing.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = AppSettingsService();
  String _homeCurrency = 'PHP';

  @override
  void initState() {
    super.initState();
    context.read<ThemeProvider>().initialize();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final currency = await _settings.getHomeCurrency();
        if (mounted) setState(() => _homeCurrency = currency);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not load settings.')));
        }
      }
    });
  }

  Future<void> _changePin() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change PIN'),
        content: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          TextField(
              controller: currentController,
              obscureText: true,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Current PIN')),
          TextField(
              controller: newController,
              obscureText: true,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'New PIN')),
          TextField(
              controller: confirmController,
              obscureText: true,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Confirm new PIN')),
        ]),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Change')),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    if (newController.text != confirmController.text || !RegExp(r'^\d{4}$').hasMatch(newController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter matching 4-digit PINs.')));
      return;
    }

    final lock = context.read<AppLockProvider>();
    if (!await lock.verifyCurrentPin(currentController.text)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Current PIN is incorrect.')));
      return;
    }

    final changed = await lock.changePin(newController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(changed ? 'PIN changed successfully.' : 'Could not change PIN.'),
    ));
  }

  Future<void> _exportCsv() async {
    final provider = context.read<TransactionProvider>();
    if (provider.transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No transactions to export.')));
      return;
    }

    final buffer = StringBuffer('id,walletId,type,amount,currencyCode,category,note,date,referenceNo\n');
    for (final transaction in provider.transactions) {
      final note = transaction.note.replaceAll(',', ' ').replaceAll('"', '""');
      buffer.writeln(
          '"${transaction.id}","${transaction.walletId}","${transaction.type}",${transaction.amount},"${transaction.currencyCode}","${transaction.category}","$note","${DateFormat('yyyy-MM-dd').format(transaction.date)}","${transaction.referenceNo ?? ''}"');
    }

    try {
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/perapal_transactions.csv');
      await file.writeAsString(buffer.toString());
      await SharePlus.instance.share(ShareParams(files: <XFile>[XFile(file.path)], text: 'PeraPal transaction export'));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not export transactions.')));
    }
  }

  Future<void> _clearData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text('This deletes wallets, transactions, favorite pairs, settings, and your PIN. You will need to set up PeraPal again.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Clear')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final wallets = context.read<WalletProvider>();
    final transactions = context.read<TransactionProvider>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      await _settings.clearAppData();
      await context.read<AppLockProvider>().clearSetup();
      wallets.retry();
      transactions.retry();
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Could not clear app data.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockProvider>();
    final theme = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: <Widget>[
        DropdownButtonFormField<String>(
          initialValue: _homeCurrency,
          decoration: const InputDecoration(labelText: 'Home currency', border: OutlineInputBorder()),
          items: supportedCurrencies.map((code) => DropdownMenuItem(value: code, child: Text(code))).toList(),
          onChanged: (value) async {
            if (value == null) return;
            final messenger = ScaffoldMessenger.of(context);
            try {
              await _settings.setHomeCurrency(value);
              if (!mounted) return;
              setState(() => _homeCurrency = value);
              messenger.showSnackBar(const SnackBar(content: Text('Home currency updated.')));
            } catch (_) {
              if (!mounted) return;
              messenger.showSnackBar(const SnackBar(content: Text('Could not update home currency.')));
            }
          },
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          secondary: const Icon(Icons.dark_mode_outlined),
          title: const Text('Dark mode'),
          value: theme.isDark,
          onChanged: (value) => theme.setDark(value),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.pin_outlined),
          title: const Text('Change PIN'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _changePin,
        ),
        SwitchListTile(
          secondary: const Icon(Icons.fingerprint),
          title: const Text('Biometric unlock'),
          value: lock.biometricEnabled,
          onChanged: (value) async {
            final messenger = ScaffoldMessenger.of(context);
            final updated = await lock.setBiometricEnabled(value);
            if (!mounted) return;
            if (!updated) messenger.showSnackBar(SnackBar(content: Text(lock.errorMessage ?? 'Could not update biometrics.')));
          },
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.download_outlined),
          title: const Text('Export transactions to CSV'),
          subtitle: const Text('Share a CSV file'),
          onTap: _exportCsv,
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.delete_forever_outlined, color: Colors.red),
          title: const Text('Clear all data', style: TextStyle(color: Colors.red)),
          onTap: _clearData,
        ),
      ]),
    );
  }
}
