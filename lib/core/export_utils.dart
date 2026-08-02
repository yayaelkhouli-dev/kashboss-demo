// واجهة موحّدة لحفظ/فتح الملفات تعمل على سطح المكتب والويب.
// على سطح المكتب: نافذة "حفظ باسم" + فتح الملف. على الويب: تنزيل عبر المتصفح.
export 'export_utils_io.dart' if (dart.library.html) 'export_utils_web.dart';
