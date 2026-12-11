import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

class CurrencyUtils {
  static final NumberFormat _formatter = NumberFormat('#,###', 'fr_FR');

  /// Montants stockés en entiers (FC) pour éviter les erreurs décimales.
  static String format(int amountFc, {String? currency}) {
    final c = currency ?? AppConstants.currency;
    return '${_formatter.format(amountFc)} $c';
  }

  static int parse(String value) {
    final cleaned = value.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.isEmpty) return 0;
    return int.tryParse(cleaned) ?? 0;
  }
}
