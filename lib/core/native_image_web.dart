import 'dart:html' as html;
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// على الويب المسار هو رابط blob جاهز للعرض دائمًا.
bool fileExists(String path) => path.isNotEmpty;

/// عرض الصورة من رابط الـ blob (الويب).
Widget fileImage(String path, {BoxFit fit = BoxFit.cover}) =>
    Image.network(path, fit: fit);

/// ينشئ رابط blob من بايتات الصورة المرفوعة (الويب) لعرضها وتخزينها كـ"مسار".
String? objectUrlFromBytes(List<int> bytes) {
  final blob = html.Blob([Uint8List.fromList(bytes)]);
  return html.Url.createObjectUrlFromBlob(blob);
}
