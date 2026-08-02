import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/mock/mock_repositories.dart';
import '../../data/repositories.dart';
import 'claim_export.dart';

class ClaimsScreen extends StatelessWidget {
  const ClaimsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final claims = context.watch<ClaimRepository>().items;
    final clients = context.watch<ClientRepository>();
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: isWide
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _generate(context),
              backgroundColor: AppColors.navy,
              icon: const Icon(Icons.add),
              label: const Text('مطالبة جديدة'),
            ),
      body: Column(
        children: [
          if (isWide)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  const Text('المطالبات المالية',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
                  const SizedBox(width: 10),
                  StatusChip('${claims.length}', color: AppColors.teal),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => _generate(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('إنشاء مطالبة'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: claims.isEmpty
                ? EmptyState(
                    icon: Icons.request_quote_outlined,
                    message: 'لا يوجد مطالبات بعد',
                    action: FilledButton.icon(
                      onPressed: () => _generate(context),
                      icon: const Icon(Icons.add),
                      label: const Text('إنشاء مطالبة'),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: claims.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final c = claims[i];
                      return _ClaimCard(
                        claim: c,
                        clientName: clients.byId(c.clientId)?.name ?? '—',
                        onPay: () => _pay(context, c),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _generate(BuildContext context) {
    showDialog(context: context, builder: (_) => const _GenerateClaimDialog());
  }

  void _pay(BuildContext context, Claim claim) {
    showDialog(context: context, builder: (_) => _PaymentDialog(claim: claim));
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({required this.claim, required this.clientName, required this.onPay});
  final Claim claim;
  final String clientName;
  final VoidCallback onPay;

  Color get _statusColor => switch (claim.status) {
        ClaimStatus.open => AppColors.muted,
        ClaimStatus.sent => AppColors.warning,
        ClaimStatus.partiallyPaid => AppColors.teal,
        ClaimStatus.paid => AppColors.success,
      };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Text('${claim.number}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(clientName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    Text('الفترة: ${dateStr(claim.periodFrom)} — ${dateStr(claim.periodTo)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
              StatusChip(claim.status.label, color: _statusColor),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              _amount('عدد البوليصة', '${claim.waybillIds.length}'),
              _amount('إجمالي الفترة', money(claim.subtotal)),
              if (claim.previousBalance > 0) _amount('رصيد سابق', money(claim.previousBalance)),
              if (claim.discount > 0) _amount('خصم', money(claim.discount)),
              _amount('المطلوب', money(claim.total), strong: true),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                const Text('المسدد: ', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                Text(money(claim.amountPaid),
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.success)),
                const SizedBox(width: 18),
                const Text('المتبقي: ', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                Text(money(claim.outstanding),
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.danger)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _print(context),
                icon: const Icon(Icons.print_outlined, size: 16),
                label: const Text('طباعة'),
              ),
              OutlinedButton.icon(
                onPressed: () => _send(context),
                icon: const Icon(Icons.chat_outlined, size: 16),
                label: const Text('إرسال واتساب'),
              ),
              if (claim.outstanding > 0)
                FilledButton.icon(
                  onPressed: onPay,
                  icon: const Icon(Icons.payments_outlined, size: 16),
                  label: const Text('تسجيل دفعة'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  ClaimReport _report(BuildContext context) {
    final wb = context.read<WaybillRepository>();
    final dr = context.read<DriverRepository>();
    final vh = context.read<VehicleRepository>();
    final trips = <ClaimTrip>[];
    for (final id in claim.waybillIds) {
      final w = wb.byId(id);
      if (w == null) continue;
      final driverName = w.driverId == null ? '' : (dr.byId(w.driverId!)?.name ?? '');
      final vehicle = w.vehicleId == null ? null : vh.byId(w.vehicleId!);
      trips.add(ClaimTrip(w, driverName, vehicle));
    }
    trips.sort((a, b) => a.w.date.compareTo(b.w.date));
    return ClaimReport(
      company: context.read<CompanyRepository>().company,
      claim: claim,
      clientName: clientName,
      clientPhone: context.read<ClientRepository>().byId(claim.clientId)?.phone ?? '',
      trips: trips,
    );
  }

  Future<void> _print(BuildContext context) async {
    final path = await saveClaimPdf(_report(context));
    if (path != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ الملف: $path'), backgroundColor: AppColors.success),
      );
    }
  }

  Future<void> _send(BuildContext context) async {
    final ok = await sendClaimWhatsApp(_report(context));
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر فتح واتساب'), backgroundColor: AppColors.danger),
      );
    }
  }

  Widget _amount(String label, String value, {bool strong = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: strong ? 15 : 13,
                color: strong ? AppColors.navy : Colors.black87,
              )),
        ],
      ),
    );
  }
}

// ============ مربّع إنشاء مطالبة ============

class _GenerateClaimDialog extends StatefulWidget {
  const _GenerateClaimDialog();

  @override
  State<_GenerateClaimDialog> createState() => _GenerateClaimDialogState();
}

class _GenerateClaimDialogState extends State<_GenerateClaimDialog> {
  String? _clientId;
  final _discount = TextEditingController(text: '0');
  final _notes = TextEditingController();

  @override
  void dispose() {
    _discount.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// البوليصة غير المُطالَب بها لهذا العميل
  List<Waybill> _unbilledFor(BuildContext context, String clientId) {
    final waybills = context.read<WaybillRepository>().forClient(clientId);
    final claims = context.read<ClaimRepository>().forClient(clientId);
    final billed = <String>{for (final c in claims) ...c.waybillIds};
    return waybills
        .where((w) => w.status != WaybillStatus.cancelled && !billed.contains(w.id))
        .toList();
  }

  double _prevBalance(BuildContext context, String clientId) {
    final claims = context.read<ClaimRepository>().forClient(clientId);
    return claims.fold<double>(0, (s, c) => s + c.outstanding);
  }

  void _create() {
    if (_clientId == null) return;
    final unbilled = _unbilledFor(context, _clientId!);
    if (unbilled.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا يوجد بوليصة غير مُطالَب بها لهذا العميل')),
      );
      return;
    }
    final repo = context.read<ClaimRepository>();
    final subtotal = unbilled.fold<double>(0, (s, w) => s + w.remaining);
    final prev = _prevBalance(context, _clientId!);
    final dates = unbilled.map((w) => w.date).toList()..sort();
    final claim = Claim(
      id: newId(),
      number: repo.nextClaimNumber,
      clientId: _clientId!,
      periodFrom: dates.first,
      periodTo: dates.last,
      waybillIds: unbilled.map((w) => w.id).toList(),
      subtotal: subtotal,
      previousBalance: prev,
      discount: double.tryParse(_discount.text.trim().replaceAll(',', '')) ?? 0,
      status: ClaimStatus.open,
      notes: _notes.text.trim(),
      createdAt: DateTime.now(),
    );
    repo.add(claim);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم إنشاء المطالبة'), backgroundColor: AppColors.success),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clients = context.watch<ClientRepository>().items;
    final unbilled = _clientId == null ? <Waybill>[] : _unbilledFor(context, _clientId!);
    final subtotal = unbilled.fold<double>(0, (s, w) => s + w.remaining);
    final prev = _clientId == null ? 0.0 : _prevBalance(context, _clientId!);
    final discount = double.tryParse(_discount.text.trim().replaceAll(',', '')) ?? 0;

    return AlertDialog(
      title: const Text('إنشاء مطالبة مالية'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _clientId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'العميل'),
                items: [
                  for (final c in clients) DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (v) => setState(() => _clientId = v),
              ),
              const SizedBox(height: 16),
              if (_clientId != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(10)),
                  child: Column(
                    children: [
                      _line('عدد البوليصة غير المُطالَب بها', '${unbilled.length}'),
                      const Divider(height: 18),
                      _line('إجمالي الفترة', money(subtotal)),
                      if (prev > 0) _line('رصيد سابق مرحّل', money(prev)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _discount,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'خصم', suffixText: 'ج.م'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notes,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات (تظهر في الطباعة)',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('الإجمالي المطلوب سداده',
                          style: TextStyle(color: Colors.white70, fontSize: 13)),
                      Text(money(subtotal + prev - discount),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _clientId == null ? null : _create, child: const Text('إنشاء المطالبة')),
      ],
    );
  }

  Widget _line(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

// ============ مربّع تسجيل دفعة ============

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog({required this.claim});
  final Claim claim;

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  late final _amount = TextEditingController(text: num2(widget.claim.outstanding));
  final _checkNo = TextEditingController();
  PaymentMethod _method = PaymentMethod.cash;
  DateTime? _checkDue;

  @override
  void dispose() {
    _amount.dispose();
    _checkNo.dispose();
    super.dispose();
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;
    if (amount <= 0) return;
    context.read<ClaimRepository>().addPayment(Payment(
          id: newId(),
          clientId: widget.claim.clientId,
          claimId: widget.claim.id,
          date: DateTime.now(),
          amount: amount,
          method: _method,
          checkDueDate: _method == PaymentMethod.check ? _checkDue : null,
          checkNumber: _method == PaymentMethod.check ? _checkNo.text.trim() : '',
        ));
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم تسجيل الدفعة'), backgroundColor: AppColors.success),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCheck = _method == PaymentMethod.check;
    return AlertDialog(
      title: const Text('تسجيل دفعة'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('المتبقي على المطالبة', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    Text(money(widget.claim.outstanding),
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.danger)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'المبلغ', suffixText: 'ج.م'),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<PaymentMethod>(
                initialValue: _method,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'طريقة الدفع'),
                items: [
                  for (final m in PaymentMethod.values)
                    DropdownMenuItem(value: m, child: Text(m.label)),
                ],
                onChanged: (v) => setState(() => _method = v!),
              ),
              if (isCheck) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _checkNo,
                  decoration: const InputDecoration(labelText: 'رقم الشيك'),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 30)),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (d != null) setState(() => _checkDue = d);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'تاريخ استحقاق الشيك'),
                    child: Text(_checkDue == null ? 'اختر التاريخ' : dateStr(_checkDue!)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('تسجيل')),
      ],
    );
  }
}
