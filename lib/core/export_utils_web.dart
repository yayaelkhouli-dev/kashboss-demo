import 'dart:html' as html;
import 'dart:typed_data';

/// نسخة الويب: تنزّل الملف عبر المتصفح بدل الحفظ على القرص.
/// تُرجع اسم الملف لعرضه في رسالة التأكيد.
Future<String?> saveAndOpen(List<int> bytes, String fileName, String ext) async {
  _download(bytes, fileName);
  return fileName;
}

/// نسخة الويب للطباعة السريعة (البوليصة): تفتح ملف الـ PDF في تبويب جديد
/// ليعرضه المستخدم ويطبعه منه، ولو تعذّر ذلك تنزّله.
Future<void> openTemp(List<int> bytes, String fileName) async {
  final blob = html.Blob([Uint8List.fromList(bytes)], 'application/pdf');
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.window.open(url, '_blank');
}

/// على الويب لا نقرأ الشعار من مسار ملف على القرص.
Uint8List? readLogoBytes(String? path) => null;

void _download(List<int> bytes, String fileName) {
  final blob = html.Blob([Uint8List.fromList(bytes)]);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..download = fileName
    ..style.display = 'none';
  html.document.body!.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
}
