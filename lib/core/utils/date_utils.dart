import 'package:intl/intl.dart';

class AppDateUtils {
  static final DateFormat display = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR');
  static final DateFormat displayDate = DateFormat('dd/MM/yyyy', 'fr_FR');
  static final DateFormat displayTime = DateFormat('HH:mm', 'fr_FR');
  static final DateFormat sqlDate = DateFormat('yyyy-MM-dd');
  static final DateFormat sqlDateTime = DateFormat('yyyy-MM-dd HH:mm:ss');

  static String format(DateTime dt) => display.format(dt);
  static String formatDate(DateTime dt) => displayDate.format(dt);
  static String formatTime(DateTime dt) => displayTime.format(dt);
  static String toSql(DateTime dt) => sqlDateTime.format(dt);
  static String toSqlDate(DateTime dt) => sqlDate.format(dt);

  static DateTime? tryParse(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value.replaceFirst(' ', 'T'));
  }

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59);

  static DateTime startOfWeek(DateTime d) {
    final weekday = d.weekday;
    return startOfDay(d.subtract(Duration(days: weekday - 1)));
  }

  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
}
