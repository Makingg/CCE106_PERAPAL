import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/wallet_provider.dart';
import 'wallet_form_screen.dart';

class WalletDetailsScreen extends StatelessWidget {
  const WalletDetailsScreen({super.key, required this.walletId});

  final String walletId;

  Future<bool> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete wallet?'),
        content: const Text('This wallet will be permanently removed.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _delete(BuildContext context) async {
    if (!await _confirmDelete(context) || !context.mounted) return;

    final provider = context.read<WalletProvider>();
    final deleted = await provider.deleteWallet(walletId);
    if (!context.mounted) return;

    if (deleted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wallet deleted.')),
      );
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WalletProvider>();
    final matches = provider.wallets.where((wallet) => wallet.id == walletId);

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
          IconButton(
            tooltip: 'Edit wallet',
            onPressed: provider.isSaving
                ? null
                : () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => WalletFormScreen(wallet: wallet),
                      ),
                    );
                  },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete wallet',
            onPressed: provider.isSaving ? null : () => _delete(context),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Card(
              elevation: 0,
              color: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      wallet.currencyCode,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${wallet.currencyCode} ${wallet.balance.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      wallet.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Created'),
              subtitle: Text(wallet.createdAt.toLocal().toString()),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Last updated'),
              subtitle: Text(wallet.updatedAt.toLocal().toString()),
            ),
          ],
        ),
      ),
    );
  }
}
