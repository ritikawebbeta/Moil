// lib/modules/tour/controller/tour_controller.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../model/tour_model.dart';
import '../../../utils/app_config.dart';
import '../../../utils/api_client.dart';

enum TourStatus { initial, loading, loaded, error }

class TourController extends ChangeNotifier {
  TourStatus _status = TourStatus.initial;
  TourStatus _approvalStatus = TourStatus.initial;
  bool _approvalsFetched = false;
  List<TourModel> _tours = [];
  List<TourModel> _pendingApprovals = [];
  String? _errorMessage;
  bool _startInApplyMode = false;
  String? _lastFetchedEmployeeId;

  TourStatus get status => _status;
  TourStatus get approvalStatus => _approvalStatus;
  bool get approvalsFetched => _approvalsFetched;
  List<TourModel> get tours => _tours;
  List<TourModel> get pendingApprovals => _pendingApprovals;
  String? get errorMessage => _errorMessage;
  bool get startInApplyMode => _startInApplyMode;

  void setStartInApplyMode(bool val) {
    _startInApplyMode = val;
  }

  bool consumeStartInApplyMode() {
    if (_startInApplyMode) {
      _startInApplyMode = false;
      return true;
    }
    return false;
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

  Future<void> fetchTours(String employeeId, {bool force = false}) async {
    if (!force && _status == TourStatus.loading) {
      return;
    }
    if (!force && _status == TourStatus.loaded && _lastFetchedEmployeeId == employeeId && _tours.isNotEmpty) {
      return;
    }
    _lastFetchedEmployeeId = employeeId;
    _status = TourStatus.loading;
    notifyListeners();

    try {
      final token = await _getToken();
      final response = await ApiClient.get(
        Uri.parse('${AppConfig.baseUrl}/api/tours?employee_id=$employeeId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _tours = data.map((item) => TourModel.fromJson(item)).toList();
        _status = TourStatus.loaded;
      } else {
        _status = TourStatus.error;
      }
    } catch (e) {
      _status = TourStatus.error;
    }
    notifyListeners();
  }

  Future<bool> applyTour(TourModel tour) async {
    try {
      final token = await _getToken();
      final response = await ApiClient.post(
        Uri.parse('${AppConfig.baseUrl}/api/tours/apply'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'tour_id': tour.id,
          'destination': tour.destination,
          'start_date': tour.startDate.toIso8601String().split('T')[0],
          'end_date': tour.endDate.toIso8601String().split('T')[0],
          'purpose': tour.travelPurpose,
          'transport_mode': tour.transportMode,
          'tour_type': tour.tourType,
          'status': tour.status,
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchTours(tour.employeeId);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteTour(String tourId, {String? employeeId}) async {
    try {
      final token = await _getToken();
      await ApiClient.post(
        Uri.parse('${AppConfig.baseUrl}/api/tours/delete'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'tour_id': tourId}),
      );
      _tours.removeWhere((t) => t.id == tourId);
      if (employeeId != null && employeeId.isNotEmpty) {
        await fetchTours(employeeId);
      } else {
        notifyListeners();
      }
      return true;
    } catch (_) {
      _tours.removeWhere((t) => t.id == tourId);
      notifyListeners();
      return true;
    }
  }

  Future<void> fetchPendingApprovals({bool showLoading = true}) async {
    if (showLoading) {
      _approvalStatus = TourStatus.loading;
      notifyListeners();
    }

    try {
      final token = await _getToken();
      final response = await ApiClient.get(
        Uri.parse('${AppConfig.baseUrl}/api/tours/pending-approvals'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _pendingApprovals = data.map((item) => TourModel.fromJson(item)).toList();
        _approvalStatus = TourStatus.loaded;
        _approvalsFetched = true;
      } else {
        _approvalStatus = TourStatus.error;
      }
    } catch (e) {
      _approvalStatus = TourStatus.error;
    }
    notifyListeners();
  }

  Future<bool> approveTour(String tourId, String remarks) async {
    _errorMessage = null;
    try {
      final token = await _getToken();
      final cleanId = tourId.trim();
      final response = await ApiClient.post(
        Uri.parse('${AppConfig.baseUrl}/api/tours/approve'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'tour_id': cleanId,
          'remarks': remarks,
        }),
      );
      if (response.statusCode == 200) {
        _pendingApprovals.removeWhere((t) =>
            t.id.trim() == cleanId ||
            t.id.toString() == cleanId);
        notifyListeners();
        await fetchPendingApprovals(showLoading: false);
        await fetchTeamCalendar();
        return true;
      }
      try {
        final decoded = jsonDecode(response.body);
        _errorMessage = decoded['error']?.toString() ?? decoded['message']?.toString();
      } catch (_) {}
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    }
  }

  Future<bool> rejectTour(String tourId, String remarks) async {
    _errorMessage = null;
    try {
      final token = await _getToken();
      final cleanId = tourId.trim();
      final response = await ApiClient.post(
        Uri.parse('${AppConfig.baseUrl}/api/tours/reject'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'tour_id': cleanId,
          'remarks': remarks,
        }),
      );
      if (response.statusCode == 200) {
        _pendingApprovals.removeWhere((t) =>
            t.id.trim() == cleanId ||
            t.id.toString() == cleanId);
        notifyListeners();
        await fetchPendingApprovals(showLoading: false);
        return true;
      }
      try {
        final decoded = jsonDecode(response.body);
        _errorMessage = decoded['error']?.toString() ?? decoded['message']?.toString();
      } catch (_) {}
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    }
  }

  List<Map<String, dynamic>> _teamCalendar = [];
  List<Map<String, dynamic>> get teamCalendar => _teamCalendar;

  Future<void> fetchTeamCalendar() async {
    try {
      final token = await _getToken();
      final response = await ApiClient.get(
        Uri.parse('${AppConfig.baseUrl}/api/tours/team-calendar'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _teamCalendar = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        notifyListeners();
      }
    } catch (_) {}
  }
}
