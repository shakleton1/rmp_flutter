import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themeKey = 'theme_mode';
const _subscriptionKey = 'has_subscription';
const _requestCountKey = 'daily_request_count';
const _requestResetKey = 'daily_request_reset';

class AppState extends ChangeNotifier {
  AppState(this._prefs);

  final SharedPreferences _prefs;
  ThemeMode _themeMode = ThemeMode.system;
  bool _hasSubscription = false;
  int _requestsMadeToday = 0;
  DateTime? _lastReset;

  static const int freeDailyLimit = 10;

  ThemeMode get themeMode => _themeMode;
  bool get hasSubscription => _hasSubscription;
  int get requestsMadeToday => _requestsMadeToday;
  int get remainingRequests => hasSubscription
      ? -1
      : (freeDailyLimit - _requestsMadeToday).clamp(0, freeDailyLimit);

  Future<void> load() async {
    final themeValue = _prefs.getString(_themeKey);
    if (themeValue != null) {
      switch (themeValue) {
        case 'light':
          _themeMode = ThemeMode.light;
          break;
        case 'dark':
          _themeMode = ThemeMode.dark;
          break;
        default:
          _themeMode = ThemeMode.system;
      }
    }
    _hasSubscription = _prefs.getBool(_subscriptionKey) ?? false;
    _requestsMadeToday = _prefs.getInt(_requestCountKey) ?? 0;
    final resetString = _prefs.getString(_requestResetKey);
    if (resetString != null) {
      _lastReset = DateTime.tryParse(resetString);
    }
    _resetIfNeeded(DateTime.now());
  }

  void toggleTheme() {
    switch (_themeMode) {
      case ThemeMode.light:
        _themeMode = ThemeMode.dark;
        _prefs.setString(_themeKey, 'dark');
        break;
      case ThemeMode.dark:
        _themeMode = ThemeMode.system;
        _prefs.remove(_themeKey);
        break;
      case ThemeMode.system:
        _themeMode = ThemeMode.light;
        _prefs.setString(_themeKey, 'light');
        break;
    }
    notifyListeners();
  }

  void grantSubscription() {
    if (_hasSubscription) return;
    _hasSubscription = true;
    _prefs.setBool(_subscriptionKey, true);
    notifyListeners();
  }

  void revokeSubscription() {
    if (!_hasSubscription) return;
    _hasSubscription = false;
    _prefs.setBool(_subscriptionKey, false);
    notifyListeners();
  }

  bool get canSendRequest {
    _resetIfNeeded(DateTime.now());
    return _hasSubscription || _requestsMadeToday < freeDailyLimit;
  }

  Future<void> recordRequest() async {
    _resetIfNeeded(DateTime.now());
    if (!_hasSubscription) {
      _requestsMadeToday += 1;
      await _prefs.setInt(_requestCountKey, _requestsMadeToday);
      await _prefs.setString(_requestResetKey, _resetDateString);
      notifyListeners();
    }
  }

  void resetRequests() {
    _requestsMadeToday = 0;
    _lastReset = DateTime.now();
    _prefs
      ..setInt(_requestCountKey, _requestsMadeToday)
      ..setString(_requestResetKey, _resetDateString);
    notifyListeners();
  }

  void _resetIfNeeded(DateTime now) {
    final resetDate = _lastReset;
    if (resetDate == null || !_isSameDay(resetDate, now)) {
      _requestsMadeToday = 0;
      _lastReset = now;
      _prefs
        ..setInt(_requestCountKey, _requestsMadeToday)
        ..setString(_requestResetKey, _resetDateString);
      notifyListeners();
    }
  }

  String get _resetDateString => (_lastReset ?? DateTime.now()).toIso8601String();

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
