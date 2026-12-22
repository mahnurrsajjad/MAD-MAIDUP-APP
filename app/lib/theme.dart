import 'package:flutter/material.dart';

// MaidUp colours: wet-floor aqua, glove teal, bucket pink and boot yellow.
const ink = Color(0xFF0B3F46);
const soft = Color(0xFF4B6C71);
const teal = Color(0xFF087F78);
const tealDeep = Color(0xFF06635E);
const aqua = Color(0xFFC4ECE5);
const foam = Color(0xFFEFF9F7);
const line = Color(0xFFCFE6E2);
const lemon = Color(0xFFFFD447);
const pink = Color(0xFFFF9DB0);
const danger = Color(0xFFB3263F);

const display = 'Baloo 2';
const body = 'Figtree';

TextStyle title(double size, {Color color = ink}) =>
    TextStyle(fontFamily: display, fontSize: size, height: 1.12, fontWeight: FontWeight.w700, color: color);

ThemeData buildTheme() {
  final radius = BorderRadius.circular(14);
  OutlineInputBorder border(Color color, [double width = 1.5]) =>
      OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: color, width: width));
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: body,
    scaffoldBackgroundColor: Colors.white,
    colorScheme: ColorScheme.fromSeed(seedColor: teal).copyWith(primary: teal, surface: Colors.white, onSurface: ink, error: danger),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    appBarTheme: AppBarTheme(
      backgroundColor: aqua, foregroundColor: ink, elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
      titleTextStyle: title(22),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: teal, foregroundColor: Colors.white, minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontFamily: body, fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: tealDeep, minimumSize: const Size(64, 46), side: const BorderSide(color: Color(0xFF8CC6BE), width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontFamily: body, fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: teal, textStyle: const TextStyle(fontFamily: body, fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Colors.white, errorMaxLines: 3,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(const Color(0xFFA9CFC9)), enabledBorder: border(const Color(0xFFA9CFC9)),
      focusedBorder: border(teal, 2), errorBorder: border(danger), focusedErrorBorder: border(danger, 2),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white, indicatorColor: aqua, elevation: 8, height: 68,
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontFamily: body, fontSize: 12, fontWeight: FontWeight.w700, color: ink)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating, backgroundColor: ink, shape: RoundedRectangleBorder(borderRadius: radius),
      contentTextStyle: const TextStyle(fontFamily: body, fontSize: 15, color: Colors.white, fontWeight: FontWeight.w600),
    ),
    dividerTheme: const DividerThemeData(color: line, thickness: 1.5),
  );
}

/* Text helpers. Dates travel as plain "YYYY-MM-DD" text in Pakistan time. */

String rs(num amount) => 'Rs ${amount.toInt().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}';

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

DateTime _utc(String date) => DateTime.parse('${date}T00:00:00Z');
String dateText(DateTime d) => d.toIso8601String().substring(0, 10);
String todayPk() => dateText(DateTime.now().toUtc().add(const Duration(hours: 5)));
String addDays(String date, int days) => dateText(_utc(date).add(Duration(days: days)));
int weekdayIndex(String date) => _utc(date).weekday - 1; // Monday is 0
int dayNumber(String date) => _utc(date).day;
String monthName(String date) => _months[_utc(date).month - 1];
String longDate(String date) => '${_days[weekdayIndex(date)]} ${dayNumber(date)} ${monthName(date)}';
String shortDate(String date) => '${_days[weekdayIndex(date)].substring(0, 3)} ${dayNumber(date)} ${monthName(date).substring(0, 3)}';
String plural(int count, String word) => '$count $word${count == 1 ? '' : 's'}';

String timeAgo(String iso) {
  final minutes = DateTime.now().toUtc().difference(DateTime.parse(iso).toUtc()).inMinutes;
  if (minutes < 1) return 'just now';
  if (minutes < 60) return '$minutes min ago';
  if (minutes < 24 * 60) return '${minutes ~/ 60} h ago';
  return '${minutes ~/ (24 * 60)} days ago';
}

String clock(int hour) => '${(hour + 11) % 12 + 1} ${hour < 12 ? 'AM' : 'PM'}';
String blockLabel(String start, [int blocks = 1]) {
  final hour = int.parse(start.substring(0, 2));
  return '${clock(hour)} to ${clock(hour + blocks * 2)}';
}
