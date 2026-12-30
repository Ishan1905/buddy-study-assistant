import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/timer_state.dart';

/// Persists active timer state locally so app backgrounding or restarts
/// preserve drift-free progress.
class TimerPersistence {
  TimerPersistence(this._prefs);

  final SharedPreferences _prefs;

  TimerState? load() {
    final raw = _prefs.getString(AppConstants.prefTimerState);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return TimerState.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(TimerState state) async {
    if (state.isIdle) {
      await _prefs.remove(AppConstants.prefTimerState);
      return;
    }
    await _prefs.setString(
      AppConstants.prefTimerState,
      jsonEncode(state.toJson()),
    );
  }

  Future<void> clear() async {
    await _prefs.remove(AppConstants.prefTimerState);
  }
}
