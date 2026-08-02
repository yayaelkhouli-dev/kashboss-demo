import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/native_image.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/repositories.dart';

class CompanySettingsScreen extends StatefulWidget {
  const CompanySettingsScreen({super.key});

  @override
  State<CompanySettingsScreen> createState() => _CompanySettingsScreenState();
}

class _CompanySettingsScreenState extends State<CompanySettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _activity;
  late TextEditingController _phones;
  late TextEditingController _address;
  late TextEditingController _cr;
  late TextEditingController _tax;
  late TextEditingController _terms;
  late TextEditingController _startNo;
  String? _logoPath;
  String _template = 'classic';
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    final c = context.read<CompanyRepository>().company;
    _name = TextEditingController(text: c.name);
    _activity = TextEditingController(text: c.activityLine);
    _phones = TextEditingController(text: c.phones.join('، '));
    _address = TextEditingController(text: c.address);
    _cr = TextEditingController(text: c.commercialRegNo);
    _tax = TextEditingController(text: c.taxCardNo);
    _terms = TextEditingController(text: c.termsText);
    _startNo = TextEditingController(text: c.startingWaybillNumber.toString());
    _logoPath = c.logoPath;
    _template = c.waybillTemplate;
    _init = true;
  }

  @override
  void dispose() {
    for (final c in [_name, _activity, _phones, _address, _cr, _tax, _terms, _startNo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: kIsWeb,
    );
    if (res == null) return;
    final file = res.files.single;
    String? path = file.path; // مسار الملف على سطح المكتب
    if (path == null && file.bytes != null) {
      path = objectUrlFromBytes(file.bytes!); // الويب: رابط blob للعرض
    }
    if (path != null) setState(() => _logoPath = path);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final repo = context.read<CompanyRepository>();
    final phones = _phones.text
        .split(RegExp(r'[،,\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    repo.save(repo.company.copyWith(
      name: _name.text.trim(),
      activityLine: _activity.text.trim(),
      phones: phones,
      address: _address.text.trim(),
      commercialRegNo: _cr.text.trim(),
      taxCardNo: _tax.text.trim(),
      termsText: _terms.text.trim(),
      waybillTemplate: _template,
      startingWaybillNumber: int.tryParse(_startNo.text.trim()) ?? 1,
      logoPath: _logoPath,
      clearLogo: _logoPath == null,
    ));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ بيانات الشركة'), backgroundColor: AppColors.success),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Header(onSave: _save),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SectionLabel('البيانات الأساسية', icon: Icons.badge_outlined),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _LogoPicker(path: _logoPath, onPick: _pickLogo, onClear: () => setState(() => _logoPath = null)),
                                const SizedBox(width: 18),
                                Expanded(
                                  child: Column(
                                    children: [
                                      _field(_name, 'اسم الشركة', required: true),
                                      const SizedBox(height: 12),
                                      _field(_activity, 'النشاط / وصف مختصر', hint: 'نقل بضائع عام — جميع أنحاء الجمهورية'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SectionLabel('بيانات الاتصال والتسجيل', icon: Icons.contact_phone_outlined),
                            _field(_phones, 'أرقام التليفون', hint: 'افصل بين الأرقام بفاصلة'),
                            const SizedBox(height: 12),
                            _field(_address, 'العنوان'),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(child: _field(_cr, 'السجل التجاري')),
                                const SizedBox(width: 12),
                                Expanded(child: _field(_tax, 'البطاقة الضريبية')),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SectionLabel('إعدادات البوليصة', icon: Icons.receipt_long_outlined),
                            Row(
                              children: [
                                Expanded(
                                  flex: 1,
                                  child: _field(_startNo, 'بداية ترقيم البوليصة', keyboard: TextInputType.number,
                                      hint: 'رقم أول بوليصة'),
                                ),
                                const SizedBox(width: 16),
                                const Expanded(flex: 2, child: _TemplateNote()),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Text('شكل البوليصة المطبوعة',
                                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
                            const SizedBox(height: 10),
                            _TemplatePicker(
                              value: _template,
                              onChanged: (v) => setState(() => _template = v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SectionLabel('نص الشروط (يظهر أسفل البوليصة)', icon: Icons.gavel_outlined),
                            TextFormField(
                              controller: _terms,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText: 'نص الشروط والأحكام الذي يُطبع في أسفل كل بوليصة',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _save,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('حفظ البيانات'),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _field(TextEditingController c, String label,
      {String? hint, bool required = false, TextInputType? keyboard}) {
    return TextFormField(
      controller: c,
      keyboardType: keyboard,
      decoration: InputDecoration(labelText: label, hintText: hint),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null
          : null,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSave});
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;
    if (!isWide) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          const Icon(Icons.settings_outlined, color: AppColors.navy),
          const SizedBox(width: 10),
          const Text('إعدادات الشركة',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
          const Spacer(),
          FilledButton.icon(
            onPressed: onSave,
            icon: const Icon(Icons.save_outlined, size: 18),
            label: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

class _LogoPicker extends StatelessWidget {
  const _LogoPicker({required this.path, required this.onPick, required this.onClear});
  final String? path;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onPick,
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: path != null && fileExists(path!)
                ? fileImage(path!, fit: BoxFit.cover)
                : const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined, color: AppColors.muted, size: 30),
                      SizedBox(height: 6),
                      Text('شعار الشركة', style: TextStyle(color: AppColors.muted, fontSize: 11)),
                    ],
                  ),
          ),
        ),
        if (path != null)
          TextButton.icon(
            onPressed: onClear,
            icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.danger),
            label: const Text('إزالة', style: TextStyle(color: AppColors.danger, fontSize: 12)),
          ),
      ],
    );
  }
}

class _TemplateNote extends StatelessWidget {
  const _TemplateNote();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: AppColors.teal),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'يبدأ البرنامج ترقيم البوليصة من هذا الرقم؛ لمتابعة الترقيم من الدفتر الورقي بدلًا من البدء من رقم ١.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplatePicker extends StatelessWidget {
  const _TemplatePicker({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  static const _templates = [
    ('classic', 'كلاسيكي', Icons.description_outlined),
    ('modern', 'عصري', Icons.dashboard_customize_outlined),
    ('duplicate', 'نسختين في ورقة', Icons.content_copy_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final t in _templates)
          GestureDetector(
            onTap: () => onChanged(t.$1),
            child: Container(
              width: 160,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: value == t.$1 ? AppColors.teal.withValues(alpha: 0.08) : AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: value == t.$1 ? AppColors.teal : AppColors.line,
                  width: value == t.$1 ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(t.$3, size: 30, color: value == t.$1 ? AppColors.teal : AppColors.muted),
                  const SizedBox(height: 8),
                  Text(t.$2,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: value == t.$1 ? AppColors.navy : AppColors.muted,
                      )),
                  if (value == t.$1) ...[
                    const SizedBox(height: 4),
                    const Icon(Icons.check_circle, size: 16, color: AppColors.teal),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
