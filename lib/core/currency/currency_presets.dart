/// Offline currency preset option for quick selection (no exchange-rate API).
class CurrencyPreset {
  const CurrencyPreset({
    required this.symbol,
    required this.code,
    required this.label,
  });

  final String symbol;
  final String code;
  final String label;
}

const List<CurrencyPreset> kCurrencyPresets = [
  CurrencyPreset(symbol: '₹', code: 'INR', label: 'Indian Rupee'),
  CurrencyPreset(symbol: '\$', code: 'USD', label: 'US Dollar'),
  CurrencyPreset(symbol: '€', code: 'EUR', label: 'Euro'),
  CurrencyPreset(symbol: '£', code: 'GBP', label: 'British Pound'),
  CurrencyPreset(symbol: 'AED', code: 'AED', label: 'UAE Dirham'),
  CurrencyPreset(symbol: '¥', code: 'JPY', label: 'Japanese Yen'),
  CurrencyPreset(symbol: '৳', code: 'BDT', label: 'Bangladeshi Taka'),
  CurrencyPreset(symbol: 'Rs', code: 'NPR', label: 'Nepalese Rupee'),
];

/// Simple offline number formatter that keeps custom symbols/codes intact.
String formatMoney(double amount, String symbol) {
  final isNegative = amount < 0;
  final absVal = amount.abs();
  final hasDecimals = (absVal - absVal.truncateToDouble()).abs() > 0.001;
  final formatted =
      hasDecimals ? absVal.toStringAsFixed(2) : absVal.toStringAsFixed(0);
  final parts = formatted.split('.');
  final intPart = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  final joined = parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  return '${isNegative ? '-' : ''}$symbol$joined';
}
