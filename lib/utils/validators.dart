// Fixed currencies prevent inconsistent currency codes across wallets.
const List<String> supportedCurrencies = <String>[
  'PHP',
  'USD',
  'EUR',
  'JPY',
  'GBP',
  'AUD',
  'CAD',
  'SGD',
];

// Validation helpers keep form rules consistent and presentation-ready.
class WalletValidators {
  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Wallet name is required.';
    if (name.length < 2) return 'Name must be at least 2 characters.';
    if (name.length > 30) return 'Name must be 30 characters or fewer.';
    return null;
  }

  static String? validateCurrency(String? value) {
    if (value == null || value.isEmpty) return 'Please choose a currency.';
    if (!supportedCurrencies.contains(value)) {
      return 'Please choose a supported currency.';
    }
    return null;
  }

  static String? validateBalance(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Balance is required.';

    final decimalPattern = RegExp(r'^\d+(?:\.\d{1,2})?$');
    if (!decimalPattern.hasMatch(text)) {
      return 'Enter a valid number with up to 2 decimal places.';
    }

    final balance = double.tryParse(text);
    if (balance == null) return 'Enter a valid numeric balance.';
    if (balance < 0) return 'Balance cannot be negative.';

    return null;
  }

  static double parseBalance(String value) => double.parse(value.trim());
}
