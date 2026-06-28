import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static final SessionService _instance = SessionService._internal();
  factory SessionService() => _instance;
  SessionService._internal();

  Map<String, dynamic>? _user;
  Map<String, dynamic>? _route;
  Map<String, dynamic>? _shift;
  Map<String, dynamic>? _shiftSummary;

  Map<String, dynamic>? get user         => _user;
  Map<String, dynamic>? get route        => _route;
  Map<String, dynamic>? get shift        => _shift;
  Map<String, dynamic>? get shiftSummary => _shiftSummary;

  String get role  => _user?['role'] ?? '';
  bool get isAdmin => role == 'admin';
  bool get isPos   => role == 'pos';
  bool get isLoggedIn => _user != null;

  Future<void> save(Map<String, dynamic> data) async {
    _user  = data['user'];
    _route = data['route'];
    _shift = data['shift'];

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_user', jsonEncode(_user));
    if (_route != null) await prefs.setString('session_route', jsonEncode(_route));
    if (_shift != null) await prefs.setString('session_shift', jsonEncode(_shift));
  }

  Future<void> saveShiftSummary(Map<String, dynamic> summary) async {
    _shiftSummary = summary;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_shift_summary', jsonEncode(summary));
  }

  Future<void> markShiftClosed() async {
    if (_shift != null) {
      _shift!['closed_at'] = DateTime.now().toIso8601String();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('session_shift', jsonEncode(_shift));
    }
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final user    = prefs.getString('session_user');
    final route   = prefs.getString('session_route');
    final shift   = prefs.getString('session_shift');
    final summary = prefs.getString('session_shift_summary');

    if (user    != null) _user         = jsonDecode(user);
    if (route   != null) _route        = jsonDecode(route);
    if (shift   != null) _shift        = jsonDecode(shift);
    if (summary != null) _shiftSummary = jsonDecode(summary);
  }

  Future<void> clear() async {
    _user         = null;
    _route        = null;
    _shift        = null;
    _shiftSummary = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_user');
    await prefs.remove('session_route');
    await prefs.remove('session_shift');
    await prefs.remove('session_shift_summary');
  }
}