import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:url_launcher/url_launcher.dart';

import '../../core/export_utils.dart';
import '../../core/format.dart';
import '../../data/models.dart';

/// نقلة داخل المطالبة مع بيانات السائق والمركبة.
class ClaimTrip {
  final Waybill w;
  final String driverName;
  final Vehicle? vehicle;
  ClaimTrip(this.w, this.driverName, this.vehicle);
}

/// بيانات كشف المطالبة المطلوبة للطباعة والإرسال.
class ClaimReport {
  final Company company;
  final Claim claim;
  final String clientName;
  final String clientPhone;
  final List<ClaimTrip> trips;

  ClaimReport({
    required this.company,
    required this.claim,
    required this.clientName,
    required this.clientPhone,
    required this.trips,
  });

  double get freightTotal => trips.fold<double>(0, (s, t) => s + t.w.freightPrice);
  double get advanceTotal => trips.fold<double>(0, (s, t) => s + t.w.advance);
}

// ============================ طباعة PDF ============================

Future<String?> saveClaimPdf(ClaimReport r) async {
  final bytes = await buildClaimPdf(r);
  return saveAndOpen(bytes, 'مطالبة-${r.claim.number}-${r.clientName}.pdf', 'pdf');
}

Future<Uint8List> buildClaimPdf(ClaimReport r) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));

  const navy = PdfColor.fromInt(0xFF0D2B45);
  const grey = PdfColor.fromInt(0xFFBBBBBB);
  final c = r.company;
  final cl = r.claim;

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
        // ترويسة الشركة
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
        // عنوان المطالبة
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Container(
              decoration: pw.BoxDecoration(border: pw.Border.all(color: navy, width: 1.2)),
              padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 3),
              child: pw.Text('مطالبة مالية رقم ${cl.number}', style: pw.TextStyle(font: bold, fontSize: 13)),
            ),
            pw.Text('تاريخ الإصدار: ${dateStr(cl.createdAt)}',
                style: pw.TextStyle(font: regular, fontSize: 9, color: PdfColors.grey700)),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Wrap(spacing: 16, runSpacing: 4, children: [
          pw.RichText(text: pw.TextSpan(children: [
            pw.TextSpan(text: 'العميل: ', style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.grey700)),
            pw.TextSpan(text: r.clientName, style: pw.TextStyle(font: bold, fontSize: 10, color: navy)),
          ])),
          pw.RichText(text: pw.TextSpan(children: [
            pw.TextSpan(text: 'الفترة: ', style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.grey700)),
            pw.TextSpan(text: '${dateStr(cl.periodFrom)} — ${dateStr(cl.periodTo)}', style: pw.TextStyle(font: bold, fontSize: 10, color: navy)),
          ])),
          pw.RichText(text: pw.TextSpan(children: [
            pw.TextSpan(text: 'عدد البوالص: ', style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.grey700)),
            pw.TextSpan(text: '${r.trips.length}', style: pw.TextStyle(font: bold, fontSize: 10, color: navy)),
          ])),
        ]),
        pw.SizedBox(height: 8),
        // جدول البوالص
        rtlTable(const [
          'التاريخ', 'اسم السائق', 'رقم الإذن', 'نوع المركبة', 'رقم المركبة',
          'الوزن', 'نوع الحمولة', 'الكارتة', 'الإكرامية', 'السعر', 'ملاحظات',
        ], tripsData),
        pw.SizedBox(height: 10),
        // الإجماليات والملاحظات
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // ملاحظات المطالبة
            pw.Expanded(
              flex: 3,
              child: cl.notes.isEmpty
                  ? pw.SizedBox()
                  : pw.Container(
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(border: pw.Border.all(color: grey, width: 0.5)),
                      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                        pw.Text('ملاحظات:', style: pw.TextStyle(font: bold, fontSize: 9, color: navy)),
                        pw.SizedBox(height: 3),
                        pw.Text(cl.notes, style: pw.TextStyle(font: regular, fontSize: 9)),
                      ]),
                    ),
            ),
            pw.SizedBox(width: 10),
            // صندوق الإجماليات
            pw.Expanded(
              flex: 2,
              child: pw.Container(
                decoration: pw.BoxDecoration(border: pw.Border.all(color: navy, width: 1)),
                child: pw.Column(children: [
                  totalLine('إجمالي أسعار البوالص', money(r.freightTotal)),
                  if (r.advanceTotal > 0) totalLine('المقدَّم', '- ${money(r.advanceTotal)}'),
                  totalLine('إجمالي الفترة', money(cl.subtotal)),
                  if (cl.previousBalance > 0) totalLine('رصيد سابق مرحّل', money(cl.previousBalance)),
                  if (cl.discount > 0) totalLine('خصم', '- ${money(cl.discount)}'),
                  pw.Container(color: navy, child: totalLineWhite('المطلوب سداده', money(cl.total), bold)),
                  totalLine('المسدد', money(cl.amountPaid)),
                  totalLine('المتبقي', money(cl.outstanding), strong: true),
                ]),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        // التوقيعات
        pw.Row(children: [
          _sig('توقيع المستلم', bold, regular),
          _sig('ختم الشركة', bold, regular),
        ]),
      ],
    ),
  );

  return doc.save();
}

pw.Widget totalLineWhite(String label, String value, pw.Font bold) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 6),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(font: bold, fontSize: 11, color: PdfColors.white)),
          pw.Text(value, style: pw.TextStyle(font: bold, fontSize: 12, color: PdfColors.white)),
        ],
      ),
    );

pw.Widget _sig(String title, pw.Font bold, pw.Font regular) => pw.Expanded(
      child: pw.Column(children: [
        pw.SizedBox(height: 28),
        pw.Container(width: 120, height: 1, color: PdfColors.grey600),
        pw.SizedBox(height: 4),
        pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 9)),
      ]),
    );

// ============================ إرسال واتساب ============================

/// يفتح محادثة واتساب مع رقم العميل برسالة جاهزة.
Future<bool> sendClaimWhatsApp(ClaimReport r) async {
  final phone = _egyptPhone(r.clientPhone);
  final cl = r.claim;
  final msg = StringBuffer()
    ..writeln('السيد/ ${r.clientName}')
    ..writeln('مطالبة مالية رقم ${cl.number} من ${r.company.name}')
    ..writeln('الفترة: ${dateStr(cl.periodFrom)} — ${dateStr(cl.periodTo)}')
    ..writeln('عدد البوالص: ${r.trips.length}')
    ..writeln('المطلوب سداده: ${money(cl.total)}')
    ..writeln('المتبقي: ${money(cl.outstanding)}');
  if (cl.notes.isNotEmpty) msg.writeln('ملاحظات: ${cl.notes}');
  msg.writeln('مرفق كشف تفصيلي بالبوالص.');

  final url = phone.isEmpty
      ? 'https://wa.me/?text=${Uri.encodeComponent(msg.toString())}'
      : 'https://wa.me/$phone?text=${Uri.encodeComponent(msg.toString())}';
  return launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

/// يحوّل رقم مصري محلي إلى صيغة دولية لواتساب (20xxxxxxxxxx).
String _egyptPhone(String raw) {
  final d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.isEmpty) return '';
  if (d.startsWith('20')) return d;
  if (d.startsWith('0')) return '20${d.substring(1)}';
  return '20$d';
}
