import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/mock/mock_repositories.dart';
import '../../data/repositories.dart';
import '../clients/clients_screen.dart' show ListToolBar, RowMenu;
import 'vehicle_detail_screen.dart';

class VehiclesScreen extends StatelessWidget {
  const VehiclesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<VehicleRepository>();
    final items = repo.items;
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Column(
      children: [
        if (isWide)
          ListToolBar(title: 'المركبات', count: items.length, onAdd: () => _openForm(context)),
        Expanded(
          child: items.isEmpty
              ? EmptyState(
                  icon: Icons.local_shipping_outlined,
                  message: 'لا توجد مركبات بعد',
                  action: FilledButton.icon(
                    onPressed: () => _openForm(context),
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة مركبة'),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final v = items[i];
                    final owned = v.ownership == VehicleOwnership.owned;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => VehicleDetailScreen(vehicleId: v.id)),
                      ),
                      child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: AppColors.bg,
                            child: Icon(Icons.local_shipping, color: AppColors.navy),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(v.plateNumber,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                    if (v.trailerNumber.isNotEmpty)
                                      Text('  /  مقطورة ${v.trailerNumber}',
                                          style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    StatusChip(v.ownership.label,
                                        color: owned ? AppColors.success : AppColors.warning),
                                    if (v.vehicleType.isNotEmpty)
                                      _meta(Icons.category_outlined, v.vehicleType),
                                    if (!owned && v.ownerName.isNotEmpty)
                                      _meta(Icons.person_outline, v.ownerName),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (!owned)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(money(v.defaultCost),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 14)),
                                const Text('تكلفة افتراضية',
                                    style: TextStyle(fontSize: 11, color: AppColors.muted)),
                              ],
                            ),
                          RowMenu(
                            onEdit: () => _openForm(context, vehicle: v),
                            onDelete: () => _confirmDelete(context, v),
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

  void _confirmDelete(BuildContext context, Vehicle v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف المركبة'),
        content: Text('متأكد من حذف "${v.plateNumber}"؟'),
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
      context.read<VehicleRepository>().delete(v.id);
    }
  }

  void _openForm(BuildContext context, {Vehicle? vehicle}) {
    showDialog(context: context, builder: (_) => _VehicleForm(vehicle: vehicle));
  }
}

class _VehicleForm extends StatefulWidget {
  const _VehicleForm({this.vehicle});
  final Vehicle? vehicle;

  @override
  State<_VehicleForm> createState() => _VehicleFormState();
}

class _VehicleFormState extends State<_VehicleForm> {
  final _formKey = GlobalKey<FormState>();
  late final _plate = TextEditingController(text: widget.vehicle?.plateNumber ?? '');
  late final _trailer = TextEditingController(text: widget.vehicle?.trailerNumber ?? '');
  late final _type = TextEditingController(text: widget.vehicle?.vehicleType ?? '');
  late final _owner = TextEditingController(text: widget.vehicle?.ownerName ?? '');
  late final _cost = TextEditingController(
      text: widget.vehicle != null && widget.vehicle!.defaultCost > 0
          ? num2(widget.vehicle!.defaultCost)
          : '');
  late final _notes = TextEditingController(text: widget.vehicle?.notes ?? '');
  late VehicleOwnership _ownership = widget.vehicle?.ownership ?? VehicleOwnership.owned;

  @override
  void dispose() {
    for (final c in [_plate, _trailer, _type, _owner, _cost, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final repo = context.read<VehicleRepository>();
    final vehicle = Vehicle(
      id: widget.vehicle?.id ?? newId(),
      plateNumber: _plate.text.trim(),
      trailerNumber: _trailer.text.trim(),
      vehicleType: _type.text.trim(),
      ownership: _ownership,
      ownerName: _ownership == VehicleOwnership.subcontracted ? _owner.text.trim() : '',
      defaultCost: double.tryParse(_cost.text.trim().replaceAll(',', '')) ?? 0,
      notes: _notes.text.trim(),
    );
    widget.vehicle == null ? repo.add(vehicle) : repo.update(vehicle);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final subcontracted = _ownership == VehicleOwnership.subcontracted;
    return AlertDialog(
      title: Text(widget.vehicle == null ? 'إضافة مركبة' : 'تعديل مركبة'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _plate,
                        decoration: const InputDecoration(labelText: 'رقم اللوحة'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'مطلوب' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _trailer,
                        decoration: const InputDecoration(labelText: 'رقم المقطورة'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _type,
                  decoration: const InputDecoration(
                    labelText: 'نوع المركبة',
                    hintText: 'تريلا / نص نقل / مقطورة...',
                  ),
                ),
                const SizedBox(height: 16),
                SegmentedButton<VehicleOwnership>(
                  segments: const [
                    ButtonSegment(value: VehicleOwnership.owned, label: Text('ملك الشركة'), icon: Icon(Icons.verified_outlined)),
                    ButtonSegment(value: VehicleOwnership.subcontracted, label: Text('نقل بالغير'), icon: Icon(Icons.handshake_outlined)),
                  ],
                  selected: {_ownership},
                  onSelectionChanged: (s) => setState(() => _ownership = s.first),
                ),
                if (subcontracted) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _owner,
                    decoration: const InputDecoration(labelText: 'اسم مالك المركبة'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _cost,
                    decoration: const InputDecoration(
                      labelText: 'التكلفة الافتراضية (تُدفع للمالك)',
                      suffixText: 'ج.م',
                      helperText: 'رقم داخلي — لا يظهر في البوليصة المطبوعة',
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ],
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
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}
