import 'package:flutter/foundation.dart';

import '../models/wallet.dart';
import '../services/app_settings_service.dart';
import '../services/rate_service.dart';
import '../utils/money.dart';

// Dashboard state loads the home currency and converts wallet balances for display.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider({AppSettingsService? settingsService, RateService? rateService})
      : _settingsService = settingsService ?? AppSettingsService(),
        _rateService = rateService ?? RateService();

  final AppSettingsService _settingsService;
  final RateService _rateService;
  String _homeCurrency = 'PHP';
  bool _balanceHidden = false;
  bool _isLoading = true;
  String? _errorMessage;

  String get homeCurrency => _homeCurrency;
  bool get balanceHidden => _balanceHidden;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _homeCurrency = await _settingsService.getHomeCurrency();
    } catch (_) {
      _homeCurrency = 'PHP';
      _errorMessage = 'Could not load dashboard settings.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void toggleBalanceVisibility() {
    _balanceHidden = !_balanceHidden;
    notifyListeners();
  }

  Future<double> walletInHomeCurrency(Wallet wallet) async {
    if (wallet.currencyCode == _homeCurrency) return roundMoney(wallet.balance);

    try {
      final direct = await _rateService.getCachedRate(wallet.currencyCode, _homeCurrency);
      if (direct != null) return roundMoney(wallet.balance * direct);

      final inverse = await _rateService.getCachedRate(_homeCurrency, wallet.currencyCode);
      if (inverse != null && inverse != 0) {
        return roundMoney(wallet.balance / inverse);
      }
    } catch (_) {
      // A missing cached pair leaves the wallet's native balance as a safe fallback.
    }
    return roundMoney(wallet.balance);
  }

  Future<double> totalInHomeCurrency(List<Wallet> wallets) async {
    var total = 0.0;
    for (final wallet in wallets) {
      total += await walletInHomeCurrency(wallet);
    }
    return roundMoney(total);
  }
}
