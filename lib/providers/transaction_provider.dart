import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/transaction.dart';
import '../services/transaction_service.dart';

// TransactionProvider exposes the transaction stream and atomic actions to screens.
class TransactionProvider extends ChangeNotifier {
  TransactionProvider({TransactionService? service})
      : _service = service ?? TransactionService() {
    retry();
  }

  final TransactionService _service;
  StreamSubscription<List<PeraTransaction>>? _subscription;
  List<PeraTransaction> _transactions = <PeraTransaction>[];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  List<PeraTransaction> get transactions => List<PeraTransaction>.unmodifiable(_transactions);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  void retry() {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    _subscription?.cancel();
    _subscription = _service.watchTransactions().listen(
      (items) {
        _transactions = items;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = _friendlyError(error);
        notifyListeners();
      },
    );
  }

  Future<bool> add(PeraTransaction transaction) async {
    return _runSave(() => _service.addTransaction(transaction));
  }

  Future<bool> update(PeraTransaction oldTransaction, PeraTransaction newTransaction) async {
    return _runSave(() => _service.updateTransaction(oldTransaction, newTransaction));
  }

  Future<bool> delete(PeraTransaction transaction) async {
    return _runSave(() => _service.deleteTransaction(transaction));
  }

  Future<bool> _runSave(Future<void> Function() action) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseException catch (error) {
      _errorMessage = _friendlyError(error);
      return false;
    } catch (_) {
      _errorMessage = 'Could not save the transaction. Please try again.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<PeraTransaction?> exchange({
    required String sourceWalletId,
    required String destinationWalletId,
    required double amount,
    required double rate,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      return await _service.exchangeWallets(
        sourceWalletId: sourceWalletId,
        destinationWalletId: destinationWalletId,
        amount: amount,
        rate: rate,
      );
    } on FirebaseException catch (error) {
      _errorMessage = _friendlyError(error);
      return null;
    } catch (_) {
      _errorMessage = 'Could not complete the exchange. Please try again.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  String _friendlyError(Object error) {
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') return 'You do not have permission to access transactions.';
      if (error.code == 'not-found') return 'A related wallet or transaction could not be found.';
      if (error.code == 'failed-precondition') return 'Insufficient balance for this transaction.';
      if (error.code == 'unavailable' || error.code == 'network-request-failed') {
        return 'No connection. Check your internet and retry.';
      }
    }
    return 'Could not complete the transaction request.';
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
