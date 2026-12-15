import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_lock_provider.dart';

// The lock screen uses a 4-digit custom keypad and optional biometric unlock.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _pressDigit(AppLockProvider provider, String digit) async {
    if (provider.remainingLockTime > Duration.zero) return;
    HapticFeedback.lightImpact();
    provider.addPinDigit(digit);

    if (provider.enteredPin.length == 4) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final valid = await provider.submitPin();
      if (!valid && mounted) {
        await _shakeController.forward(from: 0);
        if (!mounted) return;
        final message = provider.remainingLockTime > Duration.zero
            ? 'Too many attempts. Try again in 30 seconds.'
            : 'Wrong PIN. Try again.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Widget _key(AppLockProvider provider, String label, {IconData? icon, VoidCallback? onIconTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: provider.remainingLockTime > Duration.zero
            ? null
            : () {
                if (icon == null) {
                  _pressDigit(provider, label);
                } else {
                  HapticFeedback.lightImpact();
                  onIconTap?.call();
                }
              },
        child: Ink(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade400),
          ),
          child: Center(
            child: icon == null
                ? Text(label, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))
                : Icon(icon),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppLockProvider>(
      builder: (context, provider, child) {
        final remaining = provider.remainingLockTime.inSeconds;
        final pinIndicatorColor = Theme.of(context).colorScheme.onSurface;

        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(Icons.account_balance_wallet, size: 54),
                    const SizedBox(height: 12),
                    Text('PeraPal', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 28),
                    AnimatedBuilder(
                      animation: _shakeController,
                      builder: (context, child) {
                        final offset = _shakeController.value * 10;
                        final dx = _shakeController.isAnimating
                            ? (offset % 4 < 2 ? -offset : offset)
                            : 0.0;
                        return Transform.translate(offset: Offset(dx, 0), child: child);
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List<Widget>.generate(4, (index) {
                          final filled = index < provider.enteredPin.length;
                          return Container(
                            width: 16,
                            height: 16,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filled ? pinIndicatorColor : Colors.transparent,
                              border: Border.all(color: pinIndicatorColor, width: 2),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (remaining > 0)
                      Text('Locked for ${remaining}s', style: const TextStyle(fontWeight: FontWeight.w700))
                    else
                      const Text('Enter your PIN'),
                    const SizedBox(height: 22),
                    GridView.count(
                      shrinkWrap: true,
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1,
                      physics: const NeverScrollableScrollPhysics(),
                      children: <Widget>[
                        for (final label in <String>['1', '2', '3', '4', '5', '6', '7', '8', '9'])
                          _key(provider, label),
                        provider.biometricEnabled
                            ? _key(
                                provider,
                                '',
                                icon: Icons.fingerprint,
                                onIconTap: () async {
                                  HapticFeedback.lightImpact();
                                  await provider.unlockWithBiometrics();
                                },
                              )
                            : const SizedBox(width: 68, height: 68),
                        _key(provider, '0'),
                        _key(
                          provider,
                          '',
                          icon: Icons.backspace_outlined,
                          onIconTap: provider.removePinDigit,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
