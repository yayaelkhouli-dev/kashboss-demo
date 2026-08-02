import 'package:excel/excel.dart' as xls;
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/excel_style.dart';
import '../../core/export_utils.dart';
import '../../core/format.dart';
import '../../data/models.dart';

/// نقلة داخل كشف العميل مع بيانات السائق والمركبة.
class ClientTrip {
  final Waybill w;
  final String driverName;
  final Vehicle? vehicle;
  ClientTrip(this.w, this.driverName, this.vehicle);
}

/// كشف حساب العميل: كل نقلاته + الإجماليات المالية.
class ClientStatement {
  final Company company;
  final Client client;
  final List<ClientTrip> trips;
  final double totalPaid; // إجمالي المسدّد من المطالبات

  ClientStatement({
    required this.company,
    required this.client,
    required this.trips,
    required this.totalPaid,
  });

  double get freightTotal => trips.fold<double>(0, (s, t) => s + t.w.freightPrice);
  double get advanceTotal => trips.fold<double>(0, (s, t) => s + t.w.advance);
  double get remainingTotal => freightTotal - advanceTotal;
  double get outstanding => remainingTotal - totalPaid;
}

// ============================ طباعة PDF ============================

Future<String?> saveClientPdf(ClientStatement r) async {
  final bytes = await buildClientPdf(r);
  return saveAndOpen(bytes, 'كشف-عميل-${r.client.name}.pdf', 'pdf');
}

Future<Uint8List> buildClientPdf(ClientStatement r) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));

  const navy = PdfColor.fromInt(0xFF0D2B45);
  const grey = PdfColor.fromInt(0xFFBBBBBB);
  final c = r.company;
  final cl = r.client;

  pw.ImageProvider? logo;
  final logoBytes = readLogoBytes(c.logoPath);
  if (logoBytes != null) logo = pw.MemoryImage(logoBytes);

  pw.Widget totalLine(String label, String value, {bool strong = false}) => pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 6),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: pw.TextStyle(font: strong ? bold : regular, fontSize: strong ? 11 : 9, color: strong ? navy : PdfColors.grey800)),
            pw.Text(value, style: pw.TextStyle(font: bold, fontSize: strong ? 12 : 10, color: strong ? navy : PdfColors.black)),
          ],
        ),
      );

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
    for (final t in r.trips)
      [
        dateStr(t.w.date),
        t.driverName,
        t.w.permitNumber,
        t.vehicle?.vehicleType ?? t.w.vehicleType,
        t.vehicle?.plateNumber ?? '',
        t.w.weight,
        t.w.cargoType,
        num2(t.w.tollFee),
        num2(t.w.driverTip),
        num2(t.w.freightPrice),
        t.w.notes,
      ],
  ];

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      textDirection: pw.TextDirection.rtl,
      build: (context) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text(c.name, style: pw.TextStyle(font: bold, fontSize: 16, color: navy)),
                if (c.activityLine.isNotEmpty)
                  pw.Text(c.activityLine, style: pw.TextStyle(font: regular, fontSize: 9, color: PdfColors.grey700)),
                if (c.commercialRegNo.isNotEmpty || c.taxCardNo.isNotEmpty)
                  pw.Text('س.ت: ${c.commercialRegNo}   |   ب.ض: ${c.taxCardNo}',
                      style: pw.TextStyle(font: regular, fontSize: 8, color: PdfColors.grey700)),
              ]),
            ),
            if (logo != null) pw.Container(width: 56, height: 56, child: pw.Image(logo)),
            pw.SizedBox(width: 8),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              for (final p in c.phones) pw.Text(p, style: pw.TextStyle(font: regular, fontSize: 8)),
              if (c.address.isNotEmpty) pw.Text(c.address, style: pw.TextStyle(font: regular, fontSize: 8)),
            ]),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Container(height: 2, color: navy),
        pw.SizedBox(height: 8),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Container(
              decoration: pw.BoxDecoration(border: pw.Border.all(color: navy, width: 1.2)),
              padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 3),
              child: pw.Text('كشف حساب العميل', style: pw.TextStyle(font: bold, fontSize: 13)),
            ),
            pw.Text('تاريخ الطباعة: ${dateStr(DateTime.now())}',
                style: pw.TextStyle(font: regular, fontSize: 9, color: PdfColors.grey700)),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Wrap(spacing: 16, runSpacing: 4, children: [
          pw.RichText(text: pw.TextSpan(children: [
            pw.TextSpan(text: 'العميل: ', style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.grey700)),
            pw.TextSpan(text: cl.name, style: pw.TextStyle(font: bold, fontSize: 10, color: navy)),
          ])),
          if (cl.phone.isNotEmpty)
            pw.RichText(text: pw.TextSpan(children: [
              pw.TextSpan(text: 'التليفون: ', style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.grey700)),
              pw.TextSpan(text: cl.phone, style: pw.TextStyle(font: bold, fontSize: 10, color: navy)),
            ])),
          pw.RichText(text: pw.TextSpan(children: [
            pw.TextSpan(text: 'عدد النقلات: ', style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.grey700)),
            pw.TextSpan(text: '${r.trips.length}', style: pw.TextStyle(font: bold, fontSize: 10, color: navy)),
          ])),
        ]),
        pw.SizedBox(height: 8),
        rtlTable(const [
          'التاريخ', 'اسم السائق', 'رقم الإذن', 'نوع المركبة', 'رقم المركبة',
          'الوزن', 'نوع الحمولة', 'الكارتة', 'الإكرامية', 'السعر', 'ملاحظات',
        ], tripsData),
        pw.SizedBox(height: 10),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(flex: 3, child: pw.SizedBox()),
            pw.Expanded(
              flex: 2,
              child: pw.Container(
                decoration: pw.BoxDecoration(border: pw.Border.all(color: navy, width: 1)),
                child: pw.Column(children: [
                  totalLine('إجمالي أسعار البوالص', money(r.freightTotal)),
                  if (r.advanceTotal > 0) totalLine('المقدَّم', '- ${money(r.advanceTotal)}'),
                  totalLine('إجمالي المستحق', money(r.remainingTotal)),
                  totalLine('المسدد', money(r.totalPaid)),
                  totalLine('المتبقي على العميل', money(r.outstanding), strong: true),
                ]),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  return doc.save();
}

// ============================ تصدير Excel ============================

Future<String?> exportClientExcel(ClientStatement r) async {
  final x = Xlsx('كشف العميل');
  xls.CellValue txt(String s) => xls.TextCellValue(s);
  xls.CellValue money(double v) => xls.DoubleCellValue(v);

  const cols = 11;
  x.title('كشف حساب العميل — ${r.client.name}', cols);
  x.blank();
  if (r.client.phone.isNotEmpty) x.kv('التليفون', txt(r.client.phone));
  if (r.client.address.isNotEmpty) x.kv('العنوان', txt(r.client.address));
  x.kv('عدد النقلات', xls.IntCellValue(r.trips.length));
  x.kv('إجمالي الأسعار', money(r.freightTotal));
  x.kv('إجمالي المستحق', money(r.remainingTotal));
  x.kv('المسدد', money(r.totalPaid));
  x.kv('المتبقي', money(r.outstanding));
  x.blank();

  x.section('النقلات', cols);
  x.headerRow(const [
    'التاريخ', 'اسم السائق', 'رقم الإذن', 'نوع المركبة', 'رقم المركبة',
    'الوزن', 'نوع الحمولة', 'الكارتة', 'الإكرامية', 'السعر', 'ملاحظات',
  ]);
  for (final t in r.trips) {
    x.dataRow([
      txt(dateStr(t.w.date)),
      txt(t.driverName),
      txt(t.w.permitNumber),
      txt(t.vehicle?.vehicleType ?? t.w.vehicleType),
      txt(t.vehicle?.plateNumber ?? ''),
      txt(t.w.weight),
      txt(t.w.cargoType),
      money(t.w.tollFee),
      money(t.w.driverTip),
      money(t.w.freightPrice),
      txt(t.w.notes),
    ]);
  }

  x.widths(const [13, 16, 12, 12, 13, 9, 15, 10, 10, 11, 18]);

  final bytes = x.encode();
  if (bytes == null) return null;
  return saveAndOpen(bytes, 'كشف-عميل-${r.client.name}.xlsx', 'xlsx');
}
