import 'package:intl/intl.dart';

final _money = NumberFormat('#,##0.##', 'en');
final _date = DateFormat('dd/MM/yyyy');

/// تنسيق المبلغ بالجنيه المصري: 8,500 ج.م
String money(num value) => '${_money.format(value)} ج.م';

/// المبلغ بدون العملة
String num2(num value) => _money.format(value);

/// تاريخ: 17/07/2026
String dateStr(DateTime d) => _date.format(d);

/// تفقيط مبسّط للمبلغ (يُستبدل لاحقًا بمكتبة تفقيط كاملة)
String amountInWords(num value) {
  // نسخة مبدئية — تُطوّر لاحقًا
  return 'فقط ${_money.format(value)} جنيه مصري لا غير';
}
