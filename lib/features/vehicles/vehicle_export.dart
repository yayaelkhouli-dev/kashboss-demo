import 'package:excel/excel.dart' as xls;
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/excel_style.dart';
import '../../core/export_utils.dart';
import '../../core/format.dart';
import '../../data/models.dart';

/// بيانات كشف المركبة المطلوبة للتصدير.
class VehicleReport {
  final Vehicle vehicle;
  final List<Waybill> trips;
  final List<FinanceTxn> vehicleTxns; // كل الحركات المالية على المركبة

  VehicleReport({required this.vehicle, required this.trips, required this.vehicleTxns});

  double get totalFreight => trips.fold<double>(0, (s, w) => s + w.freightPrice);
  double get totalCost => trips.fold<double>(0, (s, w) => s + w.vehicleCost);
  double get totalExpenses => vehicleTxns
      .where((t) => t.type == CashTxnType.expense)
      .fold<double>(0, (s, t) => s + t.amount);

  List<FinanceTxn> get generalExpenses => vehicleTxns
      .where((t) => t.type == CashTxnType.expense && t.waybillId == null)
      .toList();

  ({double fuel, double other}) figuresOf(String waybillId) {
    final linked = vehicleTxns.where((t) => t.waybillId == waybillId && t.type == CashTxnType.expense);
    final fuel =
        linked.where((t) => t.category == ExpenseCategory.fuel).fold<double>(0, (s, t) => s + t.amount);
    final other =
        linked.where((t) => t.category != ExpenseCategory.fuel).fold<double>(0, (s, t) => s + t.amount);
    return (fuel: fuel, other: other);
  }
}

String _vehicleTitle(Vehicle v) =>
    v.vehicleType.isNotEmpty ? '${v.plateNumber} - ${v.vehicleType}' : v.plateNumber;

// ============================ تصدير PDF ============================

Future<String?> saveVehiclePdf(VehicleReport r) async {
  final bytes = await _buildVehiclePdf(r);
  return saveAndOpen(bytes, 'كشف-مركبة-${r.vehicle.plateNumber}.pdf', 'pdf');
}

Future<Uint8List> _buildVehiclePdf(VehicleReport r) async {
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

  pw.Widget table(List<String> headers, List<List<String>> data) =>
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
          num2(w.freightPrice),
          num2(w.vehicleCost),
          num2(f.fuel),
          num2(f.other),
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
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('كشف حساب المركبة', style: pw.TextStyle(font: bold, fontSize: 16, color: navy)),
            pw.Text('تاريخ الطباعة: ${dateStr(DateTime.now())}',
                style: pw.TextStyle(font: regular, fontSize: 9, color: PdfColors.grey700)),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Container(height: 2, color: navy),
        pw.SizedBox(height: 8),
        pw.Wrap(spacing: 10, runSpacing: 4, children: [
          kv('المركبة', _vehicleTitle(r.vehicle)),
          if (r.vehicle.trailerNumber.isNotEmpty) kv('المقطورة', r.vehicle.trailerNumber),
          kv('الملكية', r.vehicle.ownership.label),
          if (r.vehicle.ownerName.isNotEmpty) kv('المالك', r.vehicle.ownerName),
          kv('عدد النقلات', '${r.trips.length}'),
          kv('إجمالي النولون', money(r.totalFreight)),
          kv('إجمالي تكلفة المركبة', money(r.totalCost)),
          kv('إجمالي المصاريف', money(r.totalExpenses)),
        ]),
        title('النقلات (المبالغ بالجنيه)'),
        table(
          const ['رقم', 'التاريخ', 'رقم الإذن', 'المسار', 'الحمولة', 'النولون', 'تكلفة المركبة', 'السولار', 'مصاريف', 'الحالة'],
          tripsData,
        ),
        if (r.generalExpenses.isNotEmpty) ...[
          title('مصاريف عامة على المركبة (غير مرتبطة بنقلة)'),
          table(
            const ['التاريخ', 'البند', 'البيان', 'المبلغ'],
            [
              for (final t in r.generalExpenses)
                [dateStr(t.date), t.category?.label ?? '', t.description, num2(t.amount)],
            ],
          ),
        ],
      ],
    ),
  );

  return doc.save();
}

// ============================ تصدير Excel ============================

Future<String?> exportVehicleExcel(VehicleReport r) async {
  final x = Xlsx('كشف المركبة');
  xls.CellValue txt(String s) => xls.TextCellValue(s);
  xls.CellValue money(double v) => xls.DoubleCellValue(v);

  const cols = 12;
  x.title('كشف حساب المركبة — ${_vehicleTitle(r.vehicle)}', cols);
  x.blank();
  if (r.vehicle.trailerNumber.isNotEmpty) x.kv('المقطورة', txt(r.vehicle.trailerNumber));
  x.kv('الملكية', txt(r.vehicle.ownership.label));
  if (r.vehicle.ownerName.isNotEmpty) x.kv('المالك', txt(r.vehicle.ownerName));
  x.kv('عدد النقلات', xls.IntCellValue(r.trips.length));
  x.kv('إجمالي النولون', money(r.totalFreight));
  x.kv('إجمالي تكلفة المركبة', money(r.totalCost));
  x.kv('إجمالي المصاريف', money(r.totalExpenses));
  x.blank();

  x.section('النقلات', cols);
  x.headerRow(const [
    'رقم', 'التاريخ', 'رقم الإذن', 'من', 'إلى', 'الحمولة', 'الوزن',
    'النولون', 'تكلفة المركبة', 'السولار', 'مصاريف', 'الحالة',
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
      money(w.freightPrice),
      money(w.vehicleCost),
      money(f.fuel),
      money(f.other),
      txt(w.status.label),
    ]);
  }

  if (r.generalExpenses.isNotEmpty) {
    x.blank();
    x.section('مصاريف عامة على المركبة', cols);
    x.headerRow(const ['التاريخ', 'البند', 'البيان', 'المبلغ']);
    for (final t in r.generalExpenses) {
      x.dataRow([txt(dateStr(t.date)), txt(t.category?.label ?? ''), txt(t.description), money(t.amount)]);
    }
  }

  x.widths(const [8, 13, 13, 18, 18, 18, 9, 12, 13, 11, 11, 13]);

  final bytes = x.encode();
  if (bytes == null) return null;
  return saveAndOpen(bytes, 'كشف-مركبة-${r.vehicle.plateNumber}.xlsx', 'xlsx');
}
