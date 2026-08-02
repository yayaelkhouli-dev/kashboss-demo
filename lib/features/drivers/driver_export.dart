import 'package:excel/excel.dart' as xls;
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/excel_style.dart';
import '../../core/export_utils.dart';
import '../../core/format.dart';
import '../../data/models.dart';

/// بيانات كشف حساب السائق المطلوبة للتصدير.
class DriverReport {
  final Driver driver;
  final List<Waybill> trips;
  final List<FinanceTxn> driverTxns; // كل الحركات المالية على السائق
  final List<DriverLeave> leaves;

  DriverReport({
    required this.driver,
    required this.trips,
    required this.driverTxns,
    required this.leaves,
  });

  double get custody =>
      _sum(CashTxnType.custodyGiven) - _sum(CashTxnType.custodyReturned);
  double get advances => _sum(CashTxnType.advance);
  double _sum(CashTxnType t) =>
      driverTxns.where((x) => x.type == t).fold<double>(0, (s, x) => s + x.amount);

  List<FinanceTxn> get advanceList =>
      driverTxns.where((t) => t.type == CashTxnType.advance).toList();
  List<FinanceTxn> get salaryPays => driverTxns
      .where((t) => t.type == CashTxnType.expense && t.category == ExpenseCategory.salary)
      .toList();

  ({double fuel, double custody, double other}) figuresOf(String waybillId) {
    final linked = driverTxns.where((t) => t.waybillId == waybillId);
    final fuel = linked
        .where((t) => t.type == CashTxnType.expense && t.category == ExpenseCategory.fuel)
        .fold<double>(0, (s, t) => s + t.amount);
    final other = linked
        .where((t) => t.type == CashTxnType.expense && t.category != ExpenseCategory.fuel)
        .fold<double>(0, (s, t) => s + t.amount);
    final custody = linked
            .where((t) => t.type == CashTxnType.custodyGiven)
            .fold<double>(0, (s, t) => s + t.amount) -
        linked
            .where((t) => t.type == CashTxnType.custodyReturned)
            .fold<double>(0, (s, t) => s + t.amount);
    return (fuel: fuel, custody: custody, other: other);
  }
}

// ============================ تصدير PDF ============================

/// يبني PDF كشف السائق ويحفظه مباشرة (نافذة "حفظ باسم" ثم يفتحه). يرجّع المسار أو null.
Future<String?> saveDriverPdf(DriverReport r) async {
  final bytes = await _buildDriverPdf(r);
  return saveAndOpen(bytes, 'كشف-${r.driver.name}.pdf', 'pdf');
}

Future<Uint8List> _buildDriverPdf(DriverReport r) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));

  const navy = PdfColor.fromInt(0xFF0D2B45);
  const grey = PdfColor.fromInt(0xFFBBBBBB);

  final doc = pw.Document();

  pw.Widget kv(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6),
        child: pw.RichText(
          text: pw.TextSpan(children: [
            pw.TextSpan(text: '$k: ', style: pw.TextStyle(font: bold, fontSize: 9, color: PdfColors.grey700)),
            pw.TextSpan(text: v, style: pw.TextStyle(font: bold, fontSize: 9, color: navy)),
          ]),
        ),
      );

  pw.Widget title(String t) => pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(top: 12, bottom: 4),
        padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 6),
        color: navy,
        child: pw.Text(t, style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.white)),
      );

  // جدول بترتيب أعمدة من اليمين لليسار (يُعكس ترتيب الأعمدة)
  pw.Widget rtlTable(List<String> headers, List<List<String>> data) =>
      pw.TableHelper.fromTextArray(
        headers: headers.reversed.toList(),
        data: [for (final row in data) row.reversed.toList()],
        headerStyle: pw.TextStyle(font: bold, fontSize: 8, color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: navy),
        cellStyle: pw.TextStyle(font: regular, fontSize: 8),
        cellAlignment: pw.Alignment.centerRight,
        headerAlignment: pw.Alignment.centerRight,
        border: pw.TableBorder.all(color: grey, width: 0.5),
      );

  final tripsData = [
    for (final w in r.trips)
      () {
        final f = r.figuresOf(w.id);
        return [
          '${w.number}',
          dateStr(w.date),
          w.permitNumber,
          '${w.fromLocation} - ${w.toLocation}',
          w.cargoType,
          num2(w.tollFee),
          num2(w.driverTip),
          num2(f.fuel),
          num2(f.custody),
          w.status.label,
        ];
      }(),
  ];

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      textDirection: pw.TextDirection.rtl,
      build: (context) => [
        // العنوان
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('كشف حساب السائق', style: pw.TextStyle(font: bold, fontSize: 16, color: navy)),
            pw.Text('تاريخ الطباعة: ${dateStr(DateTime.now())}',
                style: pw.TextStyle(font: regular, fontSize: 9, color: PdfColors.grey700)),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Container(height: 2, color: navy),
        pw.SizedBox(height: 8),
        // بيانات السائق
        pw.Wrap(spacing: 10, runSpacing: 4, children: [
          kv('الاسم', r.driver.name),
          if (r.driver.phone.isNotEmpty) kv('التليفون', r.driver.phone),
          if (r.driver.licenseNumber.isNotEmpty) kv('الرخصة', r.driver.licenseNumber),
          kv('الراتب', money(r.driver.salary)),
          kv('عدد النقلات', '${r.trips.length}'),
          kv('رصيد العهدة', money(r.custody)),
          kv('إجمالي السلف', money(r.advances)),
        ]),
        // النقلات
        title('النقلات (المبالغ بالجنيه)'),
        rtlTable(const [
          'رقم', 'التاريخ', 'رقم الإذن', 'المسار', 'الحمولة',
          'الكارتة', 'الإكرامية', 'السولار', 'العهدة', 'الحالة',
        ], tripsData),
        // السلف
        if (r.advanceList.isNotEmpty) ...[
          title('السلف'),
          rtlTable(const ['التاريخ', 'البيان', 'المبلغ'], [
            for (final t in r.advanceList)
              [dateStr(t.date), t.description.isEmpty ? 'سلفة' : t.description, num2(t.amount)],
          ]),
        ],
        // الإجازات
        if (r.leaves.isNotEmpty) ...[
          title('الإجازات'),
          rtlTable(const ['من', 'إلى', 'الأيام', 'السبب'], [
            for (final l in r.leaves)
              [dateStr(l.fromDate), dateStr(l.toDate), '${l.days}', l.reason],
          ]),
        ],
      ],
    ),
  );

  return doc.save();
}

// ============================ تصدير Excel ============================

/// يبني ملف Excel منسّق ويطلب من المستخدم مكان الحفظ. يرجّع مسار الملف أو null.
Future<String?> exportDriverExcel(DriverReport r) async {
  final x = Xlsx('كشف السائق');
  xls.CellValue txt(String s) => xls.TextCellValue(s);
  xls.CellValue money(double v) => xls.DoubleCellValue(v);

  const cols = 12;
  x.title('كشف حساب السائق — ${r.driver.name}', cols);
  x.blank();
  if (r.driver.phone.isNotEmpty) x.kv('التليفون', txt(r.driver.phone));
  if (r.driver.licenseNumber.isNotEmpty) x.kv('الرخصة', txt(r.driver.licenseNumber));
  x.kv('الراتب الشهري', money(r.driver.salary));
  x.kv('عدد النقلات', xls.IntCellValue(r.trips.length));
  x.kv('رصيد العهدة', money(r.custody));
  x.kv('إجمالي السلف', money(r.advances));
  x.blank();

  x.section('النقلات', cols);
  x.headerRow(const [
    'رقم', 'التاريخ', 'رقم الإذن', 'من', 'إلى', 'الحمولة', 'الوزن',
    'الكارتة', 'الإكرامية', 'السولار', 'العهدة', 'الحالة',
  ]);
  for (final w in r.trips) {
    final f = r.figuresOf(w.id);
    x.dataRow([
      xls.IntCellValue(w.number),
      txt(dateStr(w.date)),
      txt(w.permitNumber),
      txt(w.fromLocation),
      txt(w.toLocation),
      txt(w.cargoType),
      txt(w.weight),
      money(w.tollFee),
      money(w.driverTip),
      money(f.fuel),
      money(f.custody),
      txt(w.status.label),
    ]);
  }

  if (r.advanceList.isNotEmpty) {
    x.blank();
    x.section('السلف', cols);
    x.headerRow(const ['التاريخ', 'البيان', 'المبلغ']);
    for (final t in r.advanceList) {
      x.dataRow([txt(dateStr(t.date)), txt(t.description.isEmpty ? 'سلفة' : t.description), money(t.amount)]);
    }
  }

  if (r.leaves.isNotEmpty) {
    x.blank();
    x.section('الإجازات', cols);
    x.headerRow(const ['من', 'إلى', 'الأيام', 'السبب']);
    for (final l in r.leaves) {
      x.dataRow([txt(dateStr(l.fromDate)), txt(dateStr(l.toDate)), xls.IntCellValue(l.days), txt(l.reason)]);
    }
  }

  x.widths(const [8, 13, 13, 18, 18, 18, 9, 11, 11, 11, 11, 13]);

  final bytes = x.encode();
  if (bytes == null) return null;
  return saveAndOpen(bytes, 'كشف-${r.driver.name}.xlsx', 'xlsx');
}
