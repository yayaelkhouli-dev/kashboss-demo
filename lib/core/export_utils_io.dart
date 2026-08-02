import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

String _withExt(String path, String ext) =>
    path.toLowerCase().endsWith('.$ext') ? path : '$path.$ext';

/// يطلب من المستخدم مكان الحفظ (نافذة "حفظ باسم")، يكتب البايتات في الملف،
/// ثم يفتحه تلقائيًا على ويندوز. يرجّع مسار الملف المحفوظ أو null عند الإلغاء.
Future<String?> saveAndOpen(List<int> bytes, String fileName, String ext) async {
  final path = await FilePicker.platform.saveFile(
    dialogTitle: 'حفظ الملف',
    fileName: fileName,
    type: FileType.custom,
    allowedExtensions: [ext],
  );
  if (path == null) return null;
  final out = _withExt(path, ext);
  File(out).writeAsBytesSync(bytes);
  await _open(out);
  return out;
}

/// يحفظ الملف في مجلد مؤقت ويفتحه مباشرة بدون نافذة "حفظ باسم".
/// مناسب للطباعة السريعة (البوليصة): يُفتح في عارض PDF ومنه يُطبع.
Future<void> openTemp(List<int> bytes, String fileName) async {
  final dir = Directory.systemTemp.createTempSync('kashboss_');
  final out = '${dir.path}${Platform.pathSeparator}$fileName';
  File(out).writeAsBytesSync(bytes);
  await _open(out);
}

/// يقرأ شعار الشركة من مسار الملف على القرص (سطح المكتب).
Uint8List? readLogoBytes(String? path) {
  if (path == null) return null;
  try {
    final f = File(path);
    if (f.existsSync()) return f.readAsBytesSync();
  } catch (_) {}
  return null;
}

Future<void> _open(String path) async {
  try {
    if (Platform.isWindows) {
      await Process.start('cmd', ['/c', 'start', '', path], runInShell: true);
    } else if (Platform.isMacOS) {
      await Process.start('open', [path]);
    } else if (Platform.isLinux) {
      await Process.start('xdg-open', [path]);
    }
  } catch (_) {}
}
