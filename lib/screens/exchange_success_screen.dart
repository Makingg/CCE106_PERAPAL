import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../utils/money_format.dart';
import 'app_shell_screen.dart';

// ExchangeSuccess confirms the completed Firestore transaction.
class ExchangeSuccessScreen extends StatelessWidget {
  const ExchangeSuccessScreen({super.key, required this.transaction});

  final PeraTransaction transaction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exchange Complete')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.2, end: 1),
              duration: Duration(milliseconds: 550),
              builder: (context, value, child) => Transform.scale(scale: value, child: child),
              child: CircleAvatar(radius: 48, backgroundColor: Colors.black,
                  child: Icon(Icons.check, color: Colors.white, size: 54)),
            ),
            const SizedBox(height: 20),
            Text('Exchange successful', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text('${transaction.currencyCode} ${formatMoney(transaction.amount)}'),
            if (transaction.toAmount != null)
              Text('Received ${formatMoney(transaction.toAmount!)}'),
            if (transaction.referenceNo != null) ...<Widget>[
              const SizedBox(height: 12),
              Text('Reference: ${transaction.referenceNo}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const AppShellScreen(initialIndex: 1, initialHistoryExchangeFilter: true)),
                (route) => false,
              ),
              child: const Text('Back to Home'),
            )),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: OutlinedButton(
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const AppShellScreen(initialIndex: 1, initialHistoryExchangeFilter: true)),
                (route) => false,
              ),
              child: const Text('View in History'),
            )),
          ]),
        ),
      ),
    );
  }
}
