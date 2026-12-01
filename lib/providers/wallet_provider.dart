import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/wallet.dart';
import '../services/wallet_service.dart';

// Provider exposes wallet state to every screen and keeps business rules here.
class WalletProvider extends ChangeNotifier {
  WalletProvider({WalletService? walletService})
      : _walletService = walletService ?? WalletService() {
    retry();
  }

  final WalletService _walletService;
  StreamSubscription<List<Wallet>>? _walletSubscription;

  List<Wallet> _wallets = <Wallet>[];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  List<Wallet> get wallets => List<Wallet>.unmodifiable(_wallets);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  void retry() {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _walletSubscription?.cancel();
    _walletSubscription = _walletService.watchWallets().listen(
      (wallets) {
        _wallets = wallets;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = friendlyError(error);
        notifyListeners();
      },
    );
  }

  Future<void> refreshWallets() async {
    retry();
  }

  Future<Wallet> getWallet(String walletId) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _walletService.getWallet(walletId);
    } on FirebaseException catch (error) {
      _errorMessage = friendlyError(error);
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> createWallet({
    required String name,
    required String currencyCode,
    required double balance,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final alreadyExists = await _walletService.currencyExists(currencyCode);
      if (alreadyExists) {
        _errorMessage = 'A wallet for $currencyCode already exists.';
        return false;
      }

      final now = DateTime.now();
      await _walletService.createWallet(
        Wallet(
          id: '',
          name: name,
          currencyCode: currencyCode,
          balance: balance,
          createdAt: now,
          updatedAt: now,
        ),
      );
      return true;
    } on FirebaseException catch (error) {
      _errorMessage = friendlyError(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateWallet(Wallet wallet) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _walletService.updateWallet(wallet);
      return true;
    } on FirebaseException catch (error) {
      _errorMessage = friendlyError(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteWallet(String walletId) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _walletService.deleteWallet(walletId);
      return true;
    } on FirebaseException catch (error) {
      _errorMessage = friendlyError(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String friendlyError(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to access wallets.';
        case 'not-found':
          return 'The wallet could not be found.';
        case 'unavailable':
        case 'network-request-failed':
          return 'No connection. Check your internet and retry.';
      }
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  void dispose() {
    _walletSubscription?.cancel();
    super.dispose();
  }
}
