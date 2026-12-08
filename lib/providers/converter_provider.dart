import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/favorite_pair_service.dart';
import '../services/rate_service.dart';
import '../utils/money.dart';

// ConverterProvider manages live conversion state, cache fallback, and favorite pairs.
class ConverterProvider extends ChangeNotifier {
  ConverterProvider({RateService? rateService, FavoritePairService? favoriteService})
      : _rateService = rateService ?? RateService(),
        _favoriteService = favoriteService ?? FavoritePairService() {
    _listenFavorites();
  }

  final RateService _rateService;
  final FavoritePairService _favoriteService;
  StreamSubscription<List<String>>? _favoriteSubscription;

  String base = 'USD';
  String target = 'PHP';
  String amountText = '';
  double rate = 0;
  double result = 0;
  bool isLoading = true;
  bool isOffline = false;
  String? errorMessage;
  DateTime? updatedAt;
  Map<String, String> currencies = <String, String>{};
  List<String> favorites = <String>[];

  void _listenFavorites() {
    _favoriteSubscription = _favoriteService.watchPairs().listen((pairs) {
      favorites = pairs;
      notifyListeners();
    }, onError: (_) {
      errorMessage = 'Could not load favorite pairs.';
      notifyListeners();
    });
  }

  Future<void> initialize() async {
    await refresh(showLoading: true);
  }

  Future<void> refresh({bool showLoading = false}) async {
    if (showLoading) isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      currencies = await _rateService.fetchCurrencies();
      if (base == target) {
        rate = 1;
        isOffline = false;
        updatedAt = DateTime.now();
      } else {
        try {
          rate = await _rateService.fetchLatestRate(base, target);
          updatedAt = await _rateService.getCacheTime(base, target);
          isOffline = false;
        } catch (_) {
          final cached = await _rateService.getCachedRate(base, target);
          updatedAt = await _rateService.getCacheTime(base, target);
          if (cached != null) {
            rate = cached;
            isOffline = true;
            errorMessage = updatedAt == null
                ? 'Offline - using a cached rate'
                : 'Offline - using rates from ${updatedAt.toString().split(' ').first}';
          } else {
            rate = 0;
            isOffline = true;
            errorMessage = 'No connection and no cached rate is available.';
          }
        }
      }
      _calculate();
    } catch (_) {
      isOffline = true;
      currencies = await _safeCurrencies();
      final cached = await _safeCachedRate();
      if (cached != null) {
        rate = cached;
        updatedAt = await _safeCacheTime();
        errorMessage = updatedAt == null
            ? 'Offline - using a cached rate'
            : 'Offline - using rates from ${updatedAt.toString().split(' ').first}';
      } else {
        errorMessage = 'No connection and no cached rate is available.';
      }
      _calculate();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setAmount(String value) {
    amountText = value;
    _calculate();
    notifyListeners();
  }

  Future<void> setBase(String value) async {
    base = value;
    await refresh();
  }

  Future<void> setTarget(String value) async {
    target = value;
    await refresh();
  }

  Future<void> swap() async {
    final oldBase = base;
    base = target;
    target = oldBase;
    await refresh();
  }

  void _calculate() {
    if (isValidMoneyText(amountText) && rate > 0) {
      result = roundMoney((double.tryParse(amountText) ?? 0) * rate);
    } else {
      result = 0;
    }
  }

  Future<void> toggleFavorite() async {
    final pair = '$base/$target';
    try {
      if (favorites.contains(pair)) {
        await _favoriteService.removePair(base, target);
      } else {
        await _favoriteService.addPair(base, target);
      }
    } catch (_) {
      errorMessage = 'Could not update favorite pairs.';
      notifyListeners();
    }
  }

  Future<Map<String, String>> _safeCurrencies() async {
    try {
      return await _rateService.getCachedCurrencies();
    } catch (_) {
      return <String, String>{};
    }
  }

  Future<double?> _safeCachedRate() async {
    try {
      return await _rateService.getCachedRate(base, target);
    } catch (_) {
      return null;
    }
  }

  Future<DateTime?> _safeCacheTime() async {
    try {
      return await _rateService.getCacheTime(base, target);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _favoriteSubscription?.cancel();
    super.dispose();
  }
}
