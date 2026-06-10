import 'package:intl/intl.dart';

class DateTimeUtils {
  DateTimeUtils._();

  static final _dateTime = DateFormat('dd/MM/yyyy HH:mm');
  static final _date = DateFormat('yyyy-MM-dd');
  static final _time = DateFormat('HH:mm');

  static String formatDateTime(DateTime? value) {
    if (value == null) return '--';
    return _dateTime.format(value);
  }

  static String dateKey(DateTime value) => _date.format(value);

  static String time(DateTime value) => _time.format(value);
}
