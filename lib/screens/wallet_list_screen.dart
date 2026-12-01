import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/wallet_provider.dart';
import '../widgets/wallet_card.dart';
import 'wallet_details_screen.dart';
import 'wallet_form_screen.dart';

// The wallet list is the app's main screen and listens to Provider state.
class WalletListScreen extends StatefulWidget {
  const WalletListScreen({super.key});

  @override
  State<WalletListScreen> createState() => _WalletListScreenState();
}

class _WalletListScreenState extends State<WalletListScreen> {
  String? _lastError;

  void _showErrorOnce(WalletProvider provider) {
    final error = provider.errorMessage;
    if (error != null && error != _lastError) {
      _lastError = error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      });
    } else if (error == null) {
      _lastError = null;
    }
  }

  Future<void> _confirmAndDelete(String walletId, String walletName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete wallet?'),
        content: Text('Delete "$walletName" permanently?'),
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

    if (confirmed != true || !mounted) return;
    final provider = context.read<WalletProvider>();
    final deleted = await provider.deleteWallet(walletId);

    if (!mounted) return;
    if (deleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wallet deleted.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<WalletProvider>(
      builder: (context, provider, child) {
        _showErrorOnce(provider);

        Widget body;
        if (provider.isLoading) {
          body = const Center(child: CircularProgressIndicator());
        } else if (provider.errorMessage != null) {
          body = Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(Icons.cloud_off_outlined, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    provider.errorMessage!,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: provider.retry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        } else if (provider.wallets.isEmpty) {
          body = Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.account_balance_wallet_outlined, size: 56),
                const SizedBox(height: 12),
                Text(
                  'No wallets yet',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text('Tap + to add your first wallet.'),
              ],
            ),
          );
        } else {
          body = RefreshIndicator(
            onRefresh: provider.refreshWallets,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: provider.wallets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final wallet = provider.wallets[index];
                return WalletCard(
                  wallet: wallet,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => WalletDetailsScreen(walletId: wallet.id),
                    ),
                  ),
                  onEdit: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => WalletFormScreen(wallet: wallet),
                    ),
                  ),
                  onDelete: () => _confirmAndDelete(wallet.id, wallet.name),
                );
              },
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(title: const Text('PeraPal Wallets')),
          body: body,
          floatingActionButton: FloatingActionButton(
            tooltip: 'Add wallet',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const WalletFormScreen(),
              ),
            ),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
