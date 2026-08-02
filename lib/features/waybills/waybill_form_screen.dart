import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/mock/mock_repositories.dart';
import '../../data/repositories.dart';
import 'waybill_pdf.dart';

class WaybillFormScreen extends StatefulWidget {
  const WaybillFormScreen({super.key, this.waybill});
  final Waybill? waybill;

  @override
  State<WaybillFormScreen> createState() => _WaybillFormScreenState();
}

class _WaybillFormScreenState extends State<WaybillFormScreen> {
  final _formKey = GlobalKey<FormState>();

  String? _clientId;
  String? _driverId;
  String? _vehicleId;
  late DateTime _date;
  late final _permit = TextEditingController();
  late final _from = TextEditingController();
  late final _to = TextEditingController();
  late final _receiver = TextEditingController();
  late final _cargo = TextEditingController();
  late final _qty = TextEditingController();
  late final _weight = TextEditingController();
  late final _freight = TextEditingController();
  late final _advance = TextEditingController();
  late final _vehicleCost = TextEditingController();
  late final _tollFee = TextEditingController();
  late final _driverTip = TextEditingController();
  late final _notes = TextEditingController();
  WaybillStatus _status = WaybillStatus.issued;

  bool get isEdit => widget.waybill != null;

  @override
  void initState() {
    super.initState();
    final w = widget.waybill;
    _date = w?.date ?? DateTime.now();
    if (w != null) {
      _clientId = w.clientId;
      _driverId = w.driverId;
      _vehicleId = w.vehicleId;
      _permit.text = w.permitNumber;
      _tollFee.text = w.tollFee > 0 ? num2(w.tollFee) : '';
      _driverTip.text = w.driverTip > 0 ? num2(w.driverTip) : '';
      _from.text = w.fromLocation;
      _to.text = w.toLocation;
      _receiver.text = w.receiverName;
      _cargo.text = w.cargoType;
      _qty.text = w.quantity;
      _weight.text = w.weight;
      _freight.text = w.freightPrice > 0 ? num2(w.freightPrice) : '';
      _advance.text = w.advance > 0 ? num2(w.advance) : '';
      _vehicleCost.text = w.vehicleCost > 0 ? num2(w.vehicleCost) : '';
      _notes.text = w.notes;
      _status = w.status;
    }
  }

  @override
  void dispose() {
    for (final c in [_permit, _from, _to, _receiver, _cargo, _qty, _weight, _freight, _advance, _vehicleCost, _tollFee, _driverTip, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  double _d(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '')) ?? 0;

  double get _remaining => (_d(_freight) - _d(_advance)).clamp(-999999, 999999);
  // ربح النقلة الداخلي = السعر − (تكلفة المركبة + الكارتة + الإكرامية)
  double get _profit => _d(_freight) - _d(_vehicleCost) - _d(_tollFee) - _d(_driverTip);

  void _onClientChanged(String? id) {
    setState(() => _clientId = id);
    // أول ما يختار العميل، السعر الافتراضي ينزل تلقائي (لو الحقل فاضي)
    final client = id == null ? null : context.read<ClientRepository>().byId(id);
    if (client != null && client.defaultPrice > 0 && _freight.text.trim().isEmpty) {
      _freight.text = num2(client.defaultPrice);
      setState(() {});
    }
  }

  void _onVehicleChanged(String? id) {
    setState(() => _vehicleId = id);
    // أول ما يختار المركبة، تكلفتها الافتراضية تنزل (لو بالغير)
    final vehicle = id == null ? null : context.read<VehicleRepository>().byId(id);
    if (vehicle != null && vehicle.defaultCost > 0 && _vehicleCost.text.trim().isEmpty) {
      _vehicleCost.text = num2(vehicle.defaultCost);
      setState(() {});
    }
  }

  Waybill _build() {
    final repo = context.read<WaybillRepository>();
    final company = context.read<CompanyRepository>().company;
    final vehicle = _vehicleId == null ? null : context.read<VehicleRepository>().byId(_vehicleId!);
    return Waybill(
      id: widget.waybill?.id ?? newId(),
      number: widget.waybill?.number ?? repo.nextNumber(company.startingWaybillNumber),
      date: _date,
      clientId: _clientId!,
      driverId: _driverId,
      vehicleId: _vehicleId,
      permitNumber: _permit.text.trim(),
      vehicleType: vehicle?.vehicleType ?? '',
      fromLocation: _from.text.trim(),
      toLocation: _to.text.trim(),
      receiverName: _receiver.text.trim(),
      cargoType: _cargo.text.trim(),
      quantity: _qty.text.trim(),
      weight: _weight.text.trim(),
      freightPrice: _d(_freight),
      advance: _d(_advance),
      vehicleCost: _d(_vehicleCost),
      tollFee: _d(_tollFee),
      driverTip: _d(_driverTip),
      notes: _notes.text.trim(),
      status: _status,
    );
  }

  Future<void> _save({bool thenPrint = false}) async {
    if (!_formKey.currentState!.validate()) return;
    if (_clientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر العميل أولاً'), backgroundColor: AppColors.danger),
      );
      return;
    }
    final repo = context.read<WaybillRepository>();
    final w = _build();
    isEdit ? await repo.update(w) : await repo.add(w);
    if (!mounted) return;
    if (thenPrint) {
      await printWaybill(
        company: context.read<CompanyRepository>().company,
        w: w,
        client: context.read<ClientRepository>().byId(w.clientId),
        driver: w.driverId == null ? null : context.read<DriverRepository>().byId(w.driverId!),
        vehicle: w.vehicleId == null ? null : context.read<VehicleRepository>().byId(w.vehicleId!),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final clients = context.watch<ClientRepository>().items;
    final drivers = context.watch<DriverRepository>().items;
    final vehicles = context.watch<VehicleRepository>().items;
    // ملاحظة: صلاحية تعديل الأسعار للمدير فقط — تُضاف لاحقًا مع نظام المستخدمين

    // نوع المركبة المختارة (يظهر تلقائيًا)
    String selectedVehicleType = '';
    for (final v in vehicles) {
      if (v.id == _vehicleId) selectedVehicleType = v.vehicleType;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'تعديل بوليصة ${widget.waybill!.number}' : 'بوليصة جديدة'),
        actions: [
          TextButton.icon(
            onPressed: () => _save(thenPrint: true),
            icon: const Icon(Icons.print_outlined, color: Colors.white),
            label: const Text('حفظ وطباعة', style: TextStyle(color: Colors.white)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // بيانات أساسية
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionLabel('العميل والمسار', icon: Icons.business_outlined),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: _dropdown<String>(
                                label: 'العميل',
                                value: _clientId,
                                items: [
                                  for (final c in clients)
                                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                                ],
                                onChanged: _onClientChanged,
                                validator: (v) => v == null ? 'اختر العميل' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: _datePicker()),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _text(_permit, 'رقم الإذن'),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: _text(_from, 'من')),
                            const SizedBox(width: 12),
                            Expanded(child: _text(_to, 'إلى')),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _text(_receiver, 'جهة الاستلام'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // السيارة والسائق
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionLabel('السيارة والسائق', icon: Icons.local_shipping_outlined),
                        Row(
                          children: [
                            Expanded(
                              child: _dropdown<String>(
                                label: 'المركبة',
                                value: _vehicleId,
                                items: [
                                  for (final v in vehicles)
                                    DropdownMenuItem(
                                        value: v.id,
                                        child: Text('${v.plateNumber}${v.trailerNumber.isNotEmpty ? " / ${v.trailerNumber}" : ""}')),
                                ],
                                onChanged: _onVehicleChanged,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _dropdown<String>(
                                label: 'السائق',
                                value: _driverId,
                                items: [
                                  for (final d in drivers)
                                    DropdownMenuItem(value: d.id, child: Text(d.name)),
                                ],
                                onChanged: (v) => setState(() => _driverId = v),
                              ),
                            ),
                          ],
                        ),
                        if (selectedVehicleType.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.category_outlined, size: 16, color: AppColors.muted),
                              const SizedBox(width: 6),
                              const Text('نوع المركبة: ',
                                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
                              Text(selectedVehicleType,
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // الحمولة
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionLabel('الحمولة', icon: Icons.inventory_2_outlined),
                        _text(_cargo, 'نوع الحمولة'),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: _text(_qty, 'العدد', hint: '24 طبلية')),
                            const SizedBox(width: 12),
                            Expanded(child: _text(_weight, 'الوزن', hint: '22 طن')),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _text(_notes, 'ملاحظات', maxLines: 2),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // النولون
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionLabel('النولون والأسعار', icon: Icons.payments_outlined),
                        Row(
                          children: [
                            Expanded(child: _money(_freight, 'قيمة النولون', onChanged: () => setState(() {}))),
                            const SizedBox(width: 12),
                            Expanded(child: _money(_advance, 'المقدَّم', onChanged: () => setState(() {}))),
                            const SizedBox(width: 12),
                            Expanded(child: _remainingBox()),
                          ],
                        ),
                        const Divider(height: 28),
                        Row(
                          children: const [
                            Icon(Icons.lock_outline, size: 14, color: AppColors.muted),
                            SizedBox(width: 6),
                            Text('مصاريف داخلية — لا تظهر في البوليصة المطبوعة',
                                style: TextStyle(color: AppColors.muted, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _money(_vehicleCost, 'تكلفة المركبة',
                                  onChanged: () => setState(() {})),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _money(_tollFee, 'الكارتة', onChanged: () => setState(() {})),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _money(_driverTip, 'إكرامية السائق', onChanged: () => setState(() {})),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _profitBox(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // الحالة
                  AppCard(
                    child: Row(
                      children: [
                        const Text('حالة البوليصة:', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            children: [
                              for (final s in WaybillStatus.values)
                                ChoiceChip(
                                  label: Text(s.label),
                                  selected: _status == s,
                                  onSelected: (_) => setState(() => _status = s),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _save(),
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('حفظ'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _save(thenPrint: true),
                          icon: const Icon(Icons.print_outlined),
                          label: const Text('حفظ وطباعة'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _text(TextEditingController c, String label, {String? hint, int maxLines = 1}) {
    return TextFormField(
      controller: c,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  Widget _money(TextEditingController c, String label, {VoidCallback? onChanged, String? helper}) {
    return TextFormField(
      controller: c,
      keyboardType: TextInputType.number,
      onChanged: (_) => onChanged?.call(),
      decoration: InputDecoration(labelText: label, suffixText: 'ج.م', helperText: helper),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String? Function(T?)? validator,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: onChanged,
      validator: validator,
    );
  }

  Widget _datePicker() {
    return InkWell(
      onTap: () async {
        final d = await showDatePicker(
          context: context,
          initialDate: _date,
          firstDate: DateTime(2020),
          lastDate: DateTime(2035),
        );
        if (d != null) setState(() => _date = d);
      },
      child: InputDecorator(
        decoration: const InputDecoration(labelText: 'التاريخ'),
        child: Row(
          children: [
            const Icon(Icons.event_outlined, size: 18, color: AppColors.muted),
            const SizedBox(width: 8),
            Text(dateStr(_date)),
          ],
        ),
      ),
    );
  }

  Widget _remainingBox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('الباقي', style: TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(money(_remaining),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.danger)),
        ],
      ),
    );
  }

  Widget _profitBox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ربح النقلة (داخلي)', style: TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 4),
          Text(money(_profit),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.success)),
        ],
      ),
    );
  }
}
