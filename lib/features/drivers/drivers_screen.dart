import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/mock/mock_repositories.dart';
import '../../data/repositories.dart';
import '../clients/clients_screen.dart' show ListToolBar, RowMenu;
import 'driver_detail_screen.dart';

class DriversScreen extends StatelessWidget {
  const DriversScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<DriverRepository>();
    final items = repo.items;
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Column(
      children: [
        if (isWide)
          ListToolBar(title: 'السائقين', count: items.length, onAdd: () => _openForm(context)),
        Expanded(
          child: items.isEmpty
              ? EmptyState(
                  icon: Icons.badge_outlined,
                  message: 'لا يوجد سائقين بعد',
                  action: FilledButton.icon(
                    onPressed: () => _openForm(context),
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة سائق'),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final d = items[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => DriverDetailScreen(driverId: d.id)),
                      ),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: AppColors.bg,
                              child: Icon(Icons.person, color: AppColors.navy),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(d.name,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 14,
                                    children: [
                                      if (d.phone.isNotEmpty) _meta(Icons.phone_outlined, d.phone),
                                      if (d.licenseNumber.isNotEmpty)
                                        _meta(Icons.credit_card_outlined, 'رخصة ${d.licenseNumber}'),
                                      if (d.salary > 0)
                                        _meta(Icons.payments_outlined, 'راتب ${money(d.salary)}'),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            RowMenu(
                              onEdit: () => _openForm(context, driver: d),
                              onDelete: () => _confirmDelete(context, d),
                            ),
                            const Icon(Icons.chevron_left, color: AppColors.muted),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _meta(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.muted),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      );

  void _confirmDelete(BuildContext context, Driver d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف السائق'),
        content: Text('متأكد من حذف "${d.name}"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<DriverRepository>().delete(d.id);
    }
  }

  void _openForm(BuildContext context, {Driver? driver}) {
    showDialog(context: context, builder: (_) => _DriverForm(driver: driver));
  }
}

class _DriverForm extends StatefulWidget {
  const _DriverForm({this.driver});
  final Driver? driver;

  @override
  State<_DriverForm> createState() => _DriverFormState();
}

class _DriverFormState extends State<_DriverForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.driver?.name ?? '');
  late final _phone = TextEditingController(text: widget.driver?.phone ?? '');
  late final _license = TextEditingController(text: widget.driver?.licenseNumber ?? '');
  late final _salary = TextEditingController(
      text: widget.driver != null && widget.driver!.salary > 0 ? num2(widget.driver!.salary) : '');
  late final _notes = TextEditingController(text: widget.driver?.notes ?? '');

  @override
  void dispose() {
    for (final c in [_name, _phone, _license, _salary, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final repo = context.read<DriverRepository>();
    final driver = Driver(
      id: widget.driver?.id ?? newId(),
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      licenseNumber: _license.text.trim(),
      salary: double.tryParse(_salary.text.trim().replaceAll(',', '')) ?? 0,
      notes: _notes.text.trim(),
    );
    widget.driver == null ? repo.add(driver) : repo.update(driver);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.driver == null ? 'إضافة سائق' : 'تعديل سائق'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'اسم السائق'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'التليفون'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _license,
                      decoration: const InputDecoration(labelText: 'رقم الرخصة'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _salary,
                      decoration: const InputDecoration(labelText: 'الراتب الشهري', suffixText: 'ج.م'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notes,
                decoration: const InputDecoration(labelText: 'ملاحظات'),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}
