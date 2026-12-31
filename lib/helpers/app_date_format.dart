import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../controllers/settings_controller.dart';

/// Every date and time shown in the app follows the "Date time format"
/// chosen in Profile > Settings (client comment 12-30 #1).
///
/// The setting is a full pattern such as `MMM. dd yyyy HH:mm:ss`; the date
/// part and the time part are used on their own where only one is shown.
/// Seconds are left out of displayed times.
class AppDateFormat {
  AppDateFormat._();

  static const String defaultPattern = 'MMM. dd yyyy HH:mm:ss';
  static const String _prefsKey = 'app_date_time_format';

  static String _cached = '';

  /// Remember the chosen pattern so it is used from the next app start.
  static Future<void> remember(String pattern) async {
    final p = pattern.trim();
    if (p.isEmpty) return;
    _cached = p;
    try {
      final prefs = Get.isRegistered<SharedPreferences>()
          ? Get.find<SharedPreferences>()
          : await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, p);
    } catch (_) {}
  }

  /// Load the saved pattern (call once at start-up).
  static Future<void> init() async {
    try {
      final prefs = Get.isRegistered<SharedPreferences>()
          ? Get.find<SharedPreferences>()
          : await SharedPreferences.getInstance();
      _cached = prefs.getString(_prefsKey) ?? '';
    } catch (_) {}
  }

  static String get pattern {
    try {
      if (Get.isRegistered<SettingsController>()) {
        final v = Get.find<SettingsController>().dateTimeFormat.value.trim();
        if (v.isNotEmpty) return v;
      }
    } catch (_) {}
    return _cached.isNotEmpty ? _cached : defaultPattern;
  }

  static int _timeStart(String p) {
    final i = p.indexOf(RegExp(r'[Hhkm]'));
    return i < 0 ? p.length : i;
  }

  /// Date part of the pattern, e.g. `MMM. dd yyyy`.
  static String get datePattern {
    final p = pattern;
    final d = p.substring(0, _timeStart(p)).trim();
    return d.isEmpty ? 'MMM. dd yyyy' : d;
  }

  /// Time part of the pattern without seconds, e.g. `HH:mm` or `hh:mm a`.
  static String get timePattern {
    final p = pattern;
    var t = p.substring(_timeStart(p)).trim();
    t = t.replaceAll(RegExp(r':ss'), '').trim();
    return t.isEmpty ? 'HH:mm' : t;
  }

  static String date(DateTime? d, {String empty = '-'}) =>
      d == null ? empty : DateFormat(datePattern).format(d.toLocal());

  static String time(DateTime? d, {String empty = '-'}) =>
      d == null ? empty : DateFormat(timePattern).format(d.toLocal());

  static String dateTime(DateTime? d, {String empty = '-'}) => d == null
      ? empty
      : DateFormat('$datePattern $timePattern').format(d.toLocal());

  /// A calendar date (birthday etc.) that is stored as UTC midnight: shown
  /// without a time-zone shift.
  static String calendarDate(DateTime? d, {String empty = '-'}) => d == null
      ? empty
      : DateFormat(datePattern).format(DateTime(d.toUtc().year, d.toUtc().month, d.toUtc().day));

  static String parseAndFormatDate(String? raw, {String empty = '-'}) {
    final d = DateTime.tryParse((raw ?? '').trim());
    return d == null ? ((raw ?? '').trim().isEmpty ? empty : raw!) : date(d);
  }
}
