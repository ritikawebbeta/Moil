// lib/modules/holiday/controller/holiday_controller.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../model/holiday_model.dart';
import '../../../utils/app_config.dart';
import '../../../utils/api_client.dart';

class HolidayController extends ChangeNotifier {
  bool _isLoading = false;
  List<HolidayModel> _holidays = [];
  int _selectedYear = DateTime.now().year;
  int? _selectedMonth;

  bool get isLoading => _isLoading;
  List<HolidayModel> get holidays => _holidays;
  int get selectedYear => _selectedYear;
  int? get selectedMonth => _selectedMonth;

  /// Dynamic set of all holiday date strings ('yyyy-MM-dd')
  Set<String> get holidayDateStrings {
    return _holidays.map((h) => '${h.date.year}-${h.date.month.toString().padLeft(2, '0')}-${h.date.day.toString().padLeft(2, '0')}').toSet();
  }

  /// Dynamic check whether a specific date is a holiday
  bool isPublicClosedHoliday(DateTime date) {
    final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return holidayDateStrings.contains(key);
  }

  /// Dynamic lookup of a full holiday object on a specific date
  HolidayModel? getHoliday(DateTime date) {
    final key = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    for (final h in _holidays) {
      final hKey = '${h.date.year}-${h.date.month.toString().padLeft(2, '0')}-${h.date.day.toString().padLeft(2, '0')}';
      if (hKey == key) return h;
    }
    return null;
  }

  /// Dynamic check whether a date is a Mandatory / Public / National holiday
  bool isMandatoryHoliday(DateTime date) {
    final h = getHoliday(date);
    if (h != null) {
      final t = h.type.toLowerCase().trim();
      return h.isNational || t == 'mandatory' || t.contains('national') || t.contains('public');
    }
    return false;
  }

  /// Dynamic check whether a date is an Optional holiday
  bool isOptionalHoliday(DateTime date) {
    final h = getHoliday(date);
    if (h != null) {
      final t = h.type.toLowerCase().trim();
      return t.contains('opt') || t.contains('rh') || (!h.isNational && t != 'mandatory');
    }
    return false;
  }

  /// Dynamic lookup of a holiday name on a specific date
  String? getHolidayName(DateTime date) {
    final h = getHoliday(date);
    return h?.name;
  }

  List<HolidayModel> get filteredHolidays {
    return _holidays.where((h) {
      final yearMatch = h.date.year == _selectedYear;
      final monthMatch = _selectedMonth == null || h.date.month == _selectedMonth;
      return yearMatch && monthMatch;
    }).toList();
  }

  Future<String?> _getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJsonStr = prefs.getString('auth_user');
      if (userJsonStr != null) {
        final userMap = jsonDecode(userJsonStr);
        return userMap['token'];
      }
    } catch (_) {}
    return null;
  }

  Future<void> fetchHolidays() async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await _getToken();
      final response = await ApiClient.get(
        Uri.parse('${AppConfig.baseUrl}/api/holidays'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final List<HolidayModel> loadedList = [];
        final Set<String> seenKeys = {};

        for (final item in data) {
          final name = (item['name'] ?? '').toString().trim();
          if (name.isEmpty) continue;

          final dateParsed = DateTime.tryParse(item['date'] ?? '') ?? DateTime.now();
          final dateKey = '${dateParsed.year}-${dateParsed.month.toString().padLeft(2, '0')}-${dateParsed.day.toString().padLeft(2, '0')}';
          final type = (item['type'] ?? 'Optional').toString().trim();
          final dedupeKey = '${name.toLowerCase()}_$dateKey';

          if (!seenKeys.contains(dedupeKey)) {
            seenKeys.add(dedupeKey);
            loadedList.add(HolidayModel(
              id: item['id']?.toString() ?? '',
              name: name,
              date: dateParsed,
              type: type,
              isNational: type == 'Mandatory',
            ));
          }
        }
        _holidays = loadedList;
      }
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  void setYear(int year) {
    _selectedYear = year;
    notifyListeners();
  }

  void setMonth(int? month) {
    _selectedMonth = month;
    notifyListeners();
  }

  void resetFilters({bool notify = true}) {
    _selectedYear = DateTime.now().year;
    _selectedMonth = null;
    if (notify) {
      notifyListeners();
    }
  }
}
