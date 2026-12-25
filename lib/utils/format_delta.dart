import 'package:intl/intl.dart';

/// A signed change such as "+2.5" or "-5", in the number style of [locale].
String formatDelta(num value, String locale) =>
    NumberFormat('+#,##0.##;-#,##0.##', locale).format(value);

/// True when [value] shows as "0" once rounded to two decimals, so that it
/// is read as no change rather than "+0" or "-0".
bool isNoChange(num value) => (value * 100).round() == 0;
