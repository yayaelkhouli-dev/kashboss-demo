import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/export_utils.dart';
import '../../core/format.dart';
import '../../data/models.dart';

/// يبني PDF للبوليصة بالقالب الكلاسيكي من بيانات الشركة والبوليصة.
Future<Uint8List> buildWaybillPdf({
  required Company company,
  required Waybill w,
  Client? client,
  Driver? driver,
  Vehicle? vehicle,
}) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));
  final semibold = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));

  pw.ImageProvider? logo;
  final logoBytes = readLogoBytes(company.logoPath);
  if (logoBytes != null) logo = pw.MemoryImage(logoBytes);

  final doc = pw.Document();
  const navy = PdfColor.fromInt(0xFF0D2B45);
  const grey = PdfColor.fromInt(0xFFEEEEEE);
  const red = PdfColor.fromInt(0xFFC00000);

  pw.Widget cell(String label, String value, {int flex = 1}) => pw.Expanded(
        flex: flex,
        child: pw.Row(children: [
          pw.Container(
            width: 78,
            padding: const pw.EdgeInsets.all(6),
            color: grey,
            child: pw.Text(label, style: pw.TextStyle(font: bold, fontSize: 9)),
          ),
          pw.Expanded(
            child: pw.Container(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(value, style: pw.TextStyle(font: regular, fontSize: 9)),
            ),
          ),
        ]),
      );

  pw.Widget sectionTitle(String t) => pw.Container(
        width: double.infinity,
        color: navy,
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Center(
          child: pw.Text(t, style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.white)),
        ),
      );

  pw.Widget moneyBox(String label, String value, {PdfColor? color}) => pw.Expanded(
        child: pw.Row(children: [
          pw.Container(
            padding: const pw.EdgeInsets.all(7),
            color: grey,
            child: pw.Text(label, style: pw.TextStyle(font: bold, fontSize: 10)),
          ),
          pw.Expanded(
            child: pw.Container(
              padding: const pw.EdgeInsets.all(7),
              alignment: pw.Alignment.center,
              child: pw.Text(value,
                  style: pw.TextStyle(font: bold, fontSize: 11, color: color ?? PdfColors.black)),
            ),
          ),
        ]),
      );

  pw.Widget sig(String title, String hint) => pw.Expanded(
        child: pw.Column(children: [
          pw.SizedBox(height: 34),
          pw.Container(width: 90, height: 1, color: PdfColors.grey600),
          pw.SizedBox(height: 4),
          pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 9)),
          pw.Text(hint, style: pw.TextStyle(font: regular, fontSize: 7, color: PdfColors.grey600)),
        ]),
      );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      build: (context) => pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Container(
          decoration: pw.BoxDecoration(border: pw.Border.all(color: navy, width: 2)),
          padding: const pw.EdgeInsets.all(14),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Expanded(
                    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text(company.name, style: pw.TextStyle(font: bold, fontSize: 18, color: navy)),
                      if (company.activityLine.isNotEmpty)
                        pw.Text(company.activityLine,
                            style: pw.TextStyle(font: regular, fontSize: 9, color: PdfColors.grey700)),
                      if (company.commercialRegNo.isNotEmpty || company.taxCardNo.isNotEmpty)
                        pw.Text(
                            'س.ت: ${company.commercialRegNo}   |   ب.ض: ${company.taxCardNo}',
                            style: pw.TextStyle(font: regular, fontSize: 8, color: PdfColors.grey700)),
                    ]),
                  ),
                  if (logo != null)
                    pw.Container(width: 70, height: 70, child: pw.Image(logo))
                  else
                    pw.Container(
                      width: 66,
                      height: 66,
                      decoration: pw.BoxDecoration(
                        shape: pw.BoxShape.circle,
                        border: pw.Border.all(color: navy),
                      ),
                      alignment: pw.Alignment.center,
                      child: pw.Text('الشعار',
                          style: pw.TextStyle(font: regular, fontSize: 8, color: PdfColors.grey600)),
                    ),
                  pw.SizedBox(width: 10),
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                    for (final p in company.phones)
                      pw.Text(p, style: pw.TextStyle(font: regular, fontSize: 8)),
                    if (company.address.isNotEmpty)
                      pw.Text(company.address, style: pw.TextStyle(font: regular, fontSize: 8)),
                  ]),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Container(height: 2, color: navy),
              pw.SizedBox(height: 8),
              // Title
              pw.Center(
                child: pw.Container(
                  decoration: pw.BoxDecoration(border: pw.Border.all(color: navy, width: 1.5)),
                  padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 4),
                  child: pw.Text('بوليصة شحن', style: pw.TextStyle(font: bold, fontSize: 15)),
                ),
              ),
              pw.SizedBox(height: 8),
              // Serial + date
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('No. ${w.number}',
                      style: pw.TextStyle(font: bold, fontSize: 15, color: red)),
                  pw.Text('التاريخ: ${dateStr(w.date)}', style: pw.TextStyle(font: semibold, fontSize: 11)),
                ],
              ),
              pw.SizedBox(height: 6),
              // Client + route
              sectionTitle('بيانات العميل والمسار'),
              pw.Container(
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey700, width: 0.5)),
                child: pw.Column(children: [
                  pw.Row(children: [
                    cell('العميل', client?.name ?? '', flex: 2),
                    cell('رقم الإذن', w.permitNumber),
                  ]),
                  pw.Divider(height: 0.5, color: PdfColors.grey700),
                  pw.Row(children: [cell('من', w.fromLocation), cell('إلى', w.toLocation)]),
                  pw.Divider(height: 0.5, color: PdfColors.grey700),
                  pw.Row(children: [cell('جهة الاستلام', w.receiverName)]),
                ]),
              ),
              pw.SizedBox(height: 6),
              // Vehicle + driver
              sectionTitle('بيانات السيارة والسائق'),
              pw.Container(
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey700, width: 0.5)),
                child: pw.Column(children: [
                  pw.Row(children: [
                    cell('اسم السائق', driver?.name ?? ''),
                    cell('تليفون السائق', driver?.phone ?? ''),
                  ]),
                  pw.Divider(height: 0.5, color: PdfColors.grey700),
                  pw.Row(children: [
                    cell('رقم السيارة', vehicle?.plateNumber ?? ''),
                    cell('رقم المقطورة', vehicle?.trailerNumber ?? ''),
                  ]),
                  pw.Divider(height: 0.5, color: PdfColors.grey700),
                  pw.Row(children: [cell('نوع المركبة', w.vehicleType)]),
                ]),
              ),
              pw.SizedBox(height: 6),
              // Cargo
              sectionTitle('بيانات الحمولة'),
              pw.Container(
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey700, width: 0.5)),
                child: pw.Column(children: [
                  pw.Row(children: [
                    cell('نوع الحمولة', w.cargoType, flex: 2),
                    cell('العدد', w.quantity),
                  ]),
                  pw.Divider(height: 0.5, color: PdfColors.grey700),
                  pw.Row(children: [
                    cell('الوزن', w.weight),
                    cell('ملاحظات', w.notes, flex: 2),
                  ]),
                ]),
              ),
              pw.SizedBox(height: 6),
              // Money
              sectionTitle('النولون'),
              pw.Container(
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey700, width: 0.5)),
                child: pw.Row(children: [
                  moneyBox('قيمة النولون', money(w.freightPrice)),
                  moneyBox('المقدَّم', money(w.advance)),
                  moneyBox('الباقي', money(w.remaining), color: red),
                ]),
              ),
              pw.SizedBox(height: 4),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(5),
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey700, width: 0.5)),
                child: pw.Text(amountInWords(w.freightPrice),
                    style: pw.TextStyle(font: regular, fontSize: 9, color: PdfColors.grey800)),
              ),
              pw.Spacer(),
              // Signatures
              pw.Row(children: [
                sig('توقيع المرسل', 'الاسم والتوقيع'),
                sig('توقيع السائق', 'استلمت البضاعة بحالة جيدة'),
                sig('توقيع المستلم', 'استلمت البضاعة كاملة'),
                sig('ختم الشركة', ''),
              ]),
              pw.SizedBox(height: 8),
              if (company.termsText.isNotEmpty)
                pw.Container(
                  decoration: const pw.BoxDecoration(
                      border: pw.Border(top: pw.BorderSide(color: navy, width: 1))),
                  padding: const pw.EdgeInsets.only(top: 5),
                  child: pw.Text(company.termsText,
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(font: regular, fontSize: 7, color: PdfColors.grey700)),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  return doc.save();
}

/// يبني بوليصة PDF ويفتحها مباشرة (بدون نوافذ) — تُطبع من عارض PDF.
Future<void> printWaybill({
  required Company company,
  required Waybill w,
  Client? client,
  Driver? driver,
  Vehicle? vehicle,
}) async {
  final bytes = await buildWaybillPdf(
    company: company,
    w: w,
    client: client,
    driver: driver,
    vehicle: vehicle,
  );
  await openTemp(bytes, 'بوليصة-${w.number}.pdf');
}
