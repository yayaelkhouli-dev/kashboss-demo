import 'dart:io';

import 'package:flutter/material.dart';

/// هل يوجد ملف على هذا المسار؟ (سطح المكتب)
bool fileExists(String path) {
  try {
    return File(path).existsSync();
  } catch (_) {
    return false;
  }
}

/// عرض صورة من مسار ملف على القرص (سطح المكتب).
Widget fileImage(String path, {BoxFit fit = BoxFit.cover}) =>
    Image.file(File(path), fit: fit);

/// على سطح المكتب نستخدم مسار الملف مباشرة، فلا حاجة لإنشاء رابط.
String? objectUrlFromBytes(List<int> bytes) => null;
