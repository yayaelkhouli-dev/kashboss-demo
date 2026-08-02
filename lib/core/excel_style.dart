import 'package:excel/excel.dart';

/// أداة لبناء ورقة Excel منسّقة (RTL، عناوين ملوّنة، حدود، دمج) بسهولة.
class Xlsx {
  final Excel excel;
  final Sheet sheet;
  int _r = 0;

  Xlsx._(this.excel, this.sheet);

  factory Xlsx(String sheetName) {
    final e = Excel.createExcel();
    final s = e[sheetName];
    s.isRTL = true;
    e.setDefaultSheet(sheetName);
    try {
      e.delete('Sheet1');
    } catch (_) {}
    return Xlsx._(e, s);
  }

  static final _navy = ExcelColor.fromHexString('FF0D2B45');
  static final _line = ExcelColor.fromHexString('FFCCCCCC');
  static final _band = ExcelColor.fromHexString('FFEEF2F7');

  Border get _b => Border(borderStyle: BorderStyle.Thin, borderColorHex: _line);

  void _apply(int nCols, CellStyle style) {
    for (var c = 0; c < nCols; c++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: _r)).cellStyle = style;
    }
  }

  void _mergeRow(int span) {
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: _r),
      CellIndex.indexByColumnRow(columnIndex: span - 1, rowIndex: _r),
    );
  }

  /// عنوان رئيسي ممتد على [span] عمود.
  void title(String text, int span) {
    sheet.appendRow([TextCellValue(text)]);
    _mergeRow(span);
    _apply(span, CellStyle(bold: true, fontSize: 15, fontColorHex: _navy, horizontalAlign: HorizontalAlign.Right));
    _r++;
  }

  /// عنوان قسم بخلفية فاتحة.
  void section(String text, int span) {
    sheet.appendRow([TextCellValue(text)]);
    _mergeRow(span);
    _apply(span, CellStyle(bold: true, fontSize: 12, fontColorHex: _navy, backgroundColorHex: _band, horizontalAlign: HorizontalAlign.Right));
    _r++;
  }

  /// صف رؤوس جدول (خلفية كحلي + خط أبيض).
  void headerRow(List<String> cells) {
    sheet.appendRow([for (final c in cells) TextCellValue(c)]);
    _apply(cells.length, CellStyle(
      bold: true,
      fontColorHex: ExcelColor.white,
      backgroundColorHex: _navy,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      leftBorder: _b, rightBorder: _b, topBorder: _b, bottomBorder: _b,
    ));
    _r++;
  }

  /// صف بيانات محاط بحدود.
  void dataRow(List<CellValue?> cells) {
    sheet.appendRow(cells);
    _apply(cells.length, CellStyle(
      horizontalAlign: HorizontalAlign.Right,
      leftBorder: _b, rightBorder: _b, topBorder: _b, bottomBorder: _b,
    ));
    _r++;
  }

  /// صف "مفتاح: قيمة" (المفتاح بخط عريض).
  void kv(String key, CellValue value) {
    sheet.appendRow([TextCellValue(key), value]);
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: _r)).cellStyle =
        CellStyle(bold: true, fontColorHex: _navy, horizontalAlign: HorizontalAlign.Right);
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: _r)).cellStyle =
        CellStyle(horizontalAlign: HorizontalAlign.Right);
    _r++;
  }

  void blank() {
    sheet.appendRow([TextCellValue('')]);
    _r++;
  }

  void widths(List<double> ws) {
    for (var i = 0; i < ws.length; i++) {
      sheet.setColumnWidth(i, ws[i]);
    }
  }

  List<int>? encode() => excel.encode();
}
