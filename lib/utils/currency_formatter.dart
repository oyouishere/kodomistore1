/// Utility helper for formatting Cambodian Riel (KHR, ៛)
class CurrencyFormatter {
  /// Formats a number as KHR currency string, e.g. 12500 -> "៛12,500"
  static String formatKHR(num amount) {
    final rounded = amount.round();
    final String numStr = rounded.abs().toString();
    
    // Add thousand separators
    final result = numStr.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    
    final prefix = rounded < 0 ? '-៛' : '៛';
    return '$prefix$result';
  }
}
