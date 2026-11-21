// lib/utils/app_date_utils.dart
// Centralized dynamic date & year utility for MOIL HR System

class AppDateUtils {
  /// Generates the standard 3-year dynamic list:
  /// Current system year, Next year (+1), and Two years ahead (+2).
  ///
  /// Examples:
  /// - 2026 => [2026, 2027, 2028]
  /// - 2027 => [2027, 2028, 2029]
  /// - 2067 => [2067, 2068, 2069]
  ///
  /// If [preserveYear] is provided (e.g. for viewing historical records),
  /// it is safely included so existing data remains visible without crashing dropdowns.
  static List<int> getDynamicYears({int? baseYear, int? preserveYear}) {
    final cur = baseYear ?? DateTime.now().year;
    final list = <int>[cur, cur + 1, cur + 2];
    if (preserveYear != null && !list.contains(preserveYear)) {
      final combined = <int>[preserveYear, ...list];
      combined.sort();
      return combined;
    }
    return list;
  }

  /// Generates the standard 3-year dynamic list as Strings:
  /// E.g. ['2026', '2027', '2028']
  static List<String> getDynamicYearStrings({int? baseYear, String? preserveYear}) {
    final cur = baseYear ?? DateTime.now().year;
    final list = <String>[
      cur.toString(),
      (cur + 1).toString(),
      (cur + 2).toString(),
    ];
    if (preserveYear != null && preserveYear.isNotEmpty && !list.contains(preserveYear)) {
      final combined = <String>[preserveYear, ...list];
      combined.sort();
      return combined;
    }
    return list;
  }
}
