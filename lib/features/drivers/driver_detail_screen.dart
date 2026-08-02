import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/mock/mock_repositories.dart';
import '../../data/repositories.dart';
import 'driver_export.dart';

/// صفحة ملف السائق: تبويب النقلات (كل ما يخص النقلة) + تبويب الحساب الشخصي.
class DriverDetailScreen extends StatelessWidget {
  const DriverDetailScreen({super.key, required this.driverId});
  final String driverId;

  @override
  Widget build(BuildContext context) {
    final driverRepo = context.watch<DriverRepository>();
    final driver = driverRepo.byId(driverId);
    if (driver == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('السائق غير موجود')),
      );
    }
    final fin = context.watch<FinanceRepository>();
    final trips = [...context.watch<WaybillRepository>().forDriver(driverId)]
      ..sort((a, b) => b.date.compareTo(a.date));
    final leaves = driverRepo.leavesOf(driverId);

    final custody = fin.driverCustody(driverId);
    final driverTxns = fin.transactions.where((t) => t.driverId == driverId).toList();
    final advances = driverTxns
        .where((t) => t.type == CashTxnType.advance)
        .fold<double>(0, (s, t) => s + t.amount);
    final report = DriverReport(
      driver: driver,
      trips: trips,
      driverTxns: driverTxns,
      leaves: leaves,
    );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(driver.name),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.ios_share_outlined),
              tooltip: 'تصدير',
              onSelected: (v) async {
                final path = v == 'pdf'
                    ? await saveDriverPdf(report)
                    : await exportDriverExcel(report);
                if (path != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('تم حفظ الملف: $path'), backgroundColor: AppColors.success),
                  );
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'pdf',
                  child: Row(children: [
                    Icon(Icons.picture_as_pdf_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('تصدير PDF'),
                  ]),
                ),
                PopupMenuItem(
                  value: 'excel',
                  child: Row(children: [
                    Icon(Icons.table_chart_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('تصدير Excel'),
                  ]),
                ),
              ],
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'النقلات', icon: Icon(Icons.local_shipping_outlined)),
              Tab(text: 'الحساب الشخصي', icon: Icon(Icons.account_circle_outlined)),
            ],
          ),
        ),
        body: Column(
          children: [
            _HeaderCard(
              driver: driver,
              tripsCount: trips.length,
              custody: custody,
              advances: advances,
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _TripsTab(driverId: driverId, trips: trips),
                  _PersonalTab(driver: driver, leaves: leaves),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.driver,
    required this.tripsCount,
    required this.custody,
    required this.advances,
  });
  final Driver driver;
  final int tripsCount;
  final double custody;
  final double advances;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.blue],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: Colors.white24,
                child: Icon(Icons.person, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(driver.name,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (driver.phone.isNotEmpty) driver.phone,
                        if (driver.licenseNumber.isNotEmpty) 'رخصة ${driver.licenseNumber}',
                      ].join('  •  '),
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _HeaderStat(label: 'الراتب', value: money(driver.salary)),
              _HeaderStat(label: 'النقلات', value: '$tripsCount'),
              _HeaderStat(label: 'رصيد العهدة', value: money(custody)),
              _HeaderStat(label: 'السلف', value: money(advances)),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        ],
      ),
    );
  }
}

// ============================ تبويب النقلات ============================

class _TripsTab extends StatelessWidget {
  const _TripsTab({required this.driverId, required this.trips});
  final String driverId;
  final List<Waybill> trips;

  @override
  Widget build(BuildContext context) {
    final fin = context.watch<FinanceRepository>();

    if (trips.isEmpty) {
      return const EmptyState(
        icon: Icons.local_shipping_outlined,
        message: 'لا توجد نقلات مسجّلة لهذا السائق',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: trips.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final w = trips[i];
        final linked = fin.transactions.where((t) => t.waybillId == w.id);
        final fuel = linked
            .where((t) => t.type == CashTxnType.expense && t.category == ExpenseCategory.fuel)
            .fold<double>(0, (s, t) => s + t.amount);
        final otherExp = linked
            .where((t) => t.type == CashTxnType.expense && t.category != ExpenseCategory.fuel)
            .fold<double>(0, (s, t) => s + t.amount);
        final custody = linked
            .where((t) => t.type == CashTxnType.custodyGiven)
            .fold<double>(0, (s, t) => s + t.amount) -
            linked
                .where((t) => t.type == CashTxnType.custodyReturned)
                .fold<double>(0, (s, t) => s + t.amount);

        return AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.bg,
                    child: Text('${w.number}',
                        style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${w.fromLocation} ← ${w.toLocation}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        const SizedBox(height: 2),
                        Text(dateStr(w.date), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  StatusChip(w.status.label,
                      color: switch (w.status) {
                        WaybillStatus.delivered => AppColors.success,
                        WaybillStatus.cancelled => AppColors.danger,
                        WaybillStatus.issued => AppColors.warning,
                      }),
                ],
              ),
              const Divider(height: 20),
              // بيانات النقلة
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  if (w.permitNumber.isNotEmpty) _meta(Icons.assignment_outlined, 'رقم الإذن: ${w.permitNumber}'),
                  if (w.cargoType.isNotEmpty) _meta(Icons.inventory_2_outlined, w.cargoType),
                  if (w.weight.isNotEmpty) _meta(Icons.scale_outlined, w.weight),
                ],
              ),
              const SizedBox(height: 12),
              // أرقام النقلة (كل ما يخص النقلة مع بعضه)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Fig(label: 'الكارتة', value: money(w.tollFee), color: AppColors.warning),
                  _Fig(label: 'الإكرامية', value: money(w.driverTip), color: AppColors.warning),
                  _Fig(label: 'السولار', value: money(fuel), color: AppColors.danger),
                  _Fig(label: 'العهدة', value: money(custody), color: AppColors.blue),
                  if (otherExp > 0) _Fig(label: 'مصاريف أخرى', value: money(otherExp), color: AppColors.danger),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => _TripExpenseDialog(driverId: driverId, waybill: w),
                  ),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('تسجيل مصروف / عهدة على النقلة'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _meta(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.muted),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
        ],
      );
}

class _Fig extends StatelessWidget {
  const _Fig({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

// ============================ تبويب الحساب الشخصي ============================

class _PersonalTab extends StatelessWidget {
  const _PersonalTab({required this.driver, required this.leaves});
  final Driver driver;
  final List<DriverLeave> leaves;

  @override
  Widget build(BuildContext context) {
    final fin = context.watch<FinanceRepository>();
    final driverRepo = context.read<DriverRepository>();
    final txns = fin.transactions.where((t) => t.driverId == driver.id).toList();

    final advances = txns.where((t) => t.type == CashTxnType.advance).toList();
    final salaryPays = txns
        .where((t) => t.type == CashTxnType.expense && t.category == ExpenseCategory.salary)
        .toList();
    final custodyTxns = txns
        .where((t) => t.type == CashTxnType.custodyGiven || t.type == CashTxnType.custodyReturned)
        .toList();
    final advancesTotal = advances.fold<double>(0, (s, t) => s + t.amount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // الراتب
        Row(
          children: [
            const SectionLabel('الراتب الشهري', icon: Icons.badge_outlined),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => _AdvanceDialog(
                  driverId: driver.id,
                  type: CashTxnType.expense,
                  category: ExpenseCategory.salary,
                  title: 'صرف الراتب',
                  suggested: driver.salary,
                ),
              ),
              icon: const Icon(Icons.payments_outlined, size: 16),
              label: const Text('صرف الراتب'),
            ),
          ],
        ),
        AppCard(
          child: Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined, color: AppColors.navy),
              const SizedBox(width: 12),
              const Text('قيمة الراتب', style: TextStyle(color: AppColors.muted)),
              const Spacer(),
              Text(money(driver.salary),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.navy)),
            ],
          ),
        ),
        if (salaryPays.isNotEmpty) ...[
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [for (final t in salaryPays) _txnTile(t, AppColors.danger)],
            ),
          ),
        ],
        const SizedBox(height: 20),
        // السلف
        Row(
          children: [
            const SectionLabel('السلف', icon: Icons.request_quote_outlined),
            const Spacer(),
            Text('الإجمالي: ${money(advancesTotal)}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.danger)),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => _AdvanceDialog(driverId: driver.id, type: CashTxnType.advance, title: 'تسجيل سلفة'),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('سلفة'),
            ),
          ],
        ),
        if (advances.isEmpty)
          const AppCard(child: Center(child: Text('لا توجد سلف', style: TextStyle(color: AppColors.muted))))
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [for (final t in advances) _txnTile(t, AppColors.danger)]),
          ),
        const SizedBox(height: 20),
        // العهدة
        const SectionLabel('العهدة', icon: Icons.handshake_outlined),
        AppCard(
          child: Row(
            children: [
              const Icon(Icons.handshake_outlined, color: AppColors.warning),
              const SizedBox(width: 12),
              const Text('رصيد العهدة الحالي', style: TextStyle(color: AppColors.muted)),
              const Spacer(),
              Text(money(fin.driverCustody(driver.id)),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.warning)),
            ],
          ),
        ),
        if (custodyTxns.isNotEmpty) ...[
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final t in custodyTxns)
                  _txnTile(t, t.type == CashTxnType.custodyReturned ? AppColors.success : AppColors.warning),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        // الإجازات
        Row(
          children: [
            const SectionLabel('الإجازات', icon: Icons.beach_access_outlined),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => _LeaveDialog(driverId: driver.id),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('إجازة'),
            ),
          ],
        ),
        if (leaves.isEmpty)
          const AppCard(child: Center(child: Text('لا توجد إجازات مسجّلة', style: TextStyle(color: AppColors.muted))))
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final l in leaves)
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.bg,
                      child: Icon(Icons.beach_access_outlined, color: AppColors.teal, size: 20),
                    ),
                    title: Text('${dateStr(l.fromDate)} — ${dateStr(l.toDate)}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    subtitle: Text(l.reason.isNotEmpty ? l.reason : 'إجازة',
                        style: const TextStyle(fontSize: 12)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusChip('${l.days} يوم', color: AppColors.teal),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.muted),
                          onPressed: () => driverRepo.deleteLeave(l.id),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 30),
      ],
    );
  }

  Widget _txnTile(FinanceTxn t, Color color) {
    return ListTile(
      dense: true,
      title: Text(t.description.isNotEmpty ? t.description : t.type.label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      subtitle: Text('${t.type.label} • ${dateStr(t.date)}', style: const TextStyle(fontSize: 11)),
      trailing: Text(money(t.amount), style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 13)),
    );
  }
}

// ============================ الحوارات ============================

/// حوار تسجيل مصروف/عهدة مرتبط بنقلة معيّنة
class _TripExpenseDialog extends StatefulWidget {
  const _TripExpenseDialog({required this.driverId, required this.waybill});
  final String driverId;
  final Waybill waybill;

  @override
  State<_TripExpenseDialog> createState() => _TripExpenseDialogState();
}

class _TripExpenseDialogState extends State<_TripExpenseDialog> {
  final _amount = TextEditingController();
  final _desc = TextEditingController();
  bool _isCustody = false;
  ExpenseCategory _category = ExpenseCategory.fuel;
  String? _cashBoxId;
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    _date = widget.waybill.date;
  }

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;
    if (amount <= 0 || _cashBoxId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل المبلغ واختر الخزينة'), backgroundColor: AppColors.danger),
      );
      return;
    }
    context.read<FinanceRepository>().addTxn(FinanceTxn(
          id: newId(),
          date: _date,
          type: _isCustody ? CashTxnType.custodyGiven : CashTxnType.expense,
          amount: amount,
          cashBoxId: _cashBoxId!,
          category: _isCustody ? null : _category,
          driverId: widget.driverId,
          vehicleId: widget.waybill.vehicleId,
          waybillId: widget.waybill.id,
          description: _desc.text.trim(),
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final boxes = context.watch<FinanceRepository>().cashBoxes;
    return AlertDialog(
      title: Text('نقلة ${widget.waybill.number} — ${widget.waybill.toLocation}'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('مصروف'), icon: Icon(Icons.receipt_long_outlined)),
                  ButtonSegment(value: true, label: Text('عهدة'), icon: Icon(Icons.handshake_outlined)),
                ],
                selected: {_isCustody},
                onSelectionChanged: (s) => setState(() => _isCustody = s.first),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'المبلغ', suffixText: 'ج.م'),
              ),
              const SizedBox(height: 12),
              if (!_isCustody) ...[
                DropdownButtonFormField<ExpenseCategory>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'بند المصروف'),
                  items: [
                    for (final c in ExpenseCategory.values) DropdownMenuItem(value: c, child: Text(c.label)),
                  ],
                  onChanged: (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: 12),
              ],
              DropdownButtonFormField<String>(
                initialValue: _cashBoxId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'الخزينة (تخرج منها النقود)'),
                items: [for (final b in boxes) DropdownMenuItem(value: b.id, child: Text(b.name))],
                onChanged: (v) => setState(() => _cashBoxId = v),
              ),
              const SizedBox(height: 12),
              _DateField(date: _date, onPick: (d) => setState(() => _date = d)),
              const SizedBox(height: 12),
              TextField(
                controller: _desc,
                decoration: const InputDecoration(labelText: 'البيان / ملاحظات'),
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

/// حوار سلفة / صرف راتب (بند شخصي على السائق)
class _AdvanceDialog extends StatefulWidget {
  const _AdvanceDialog({
    required this.driverId,
    required this.type,
    required this.title,
    this.category,
    this.suggested = 0,
  });
  final String driverId;
  final CashTxnType type;
  final String title;
  final ExpenseCategory? category;
  final double suggested;

  @override
  State<_AdvanceDialog> createState() => _AdvanceDialogState();
}

class _AdvanceDialogState extends State<_AdvanceDialog> {
  late final _amount =
      TextEditingController(text: widget.suggested > 0 ? num2(widget.suggested) : '');
  final _desc = TextEditingController();
  String? _cashBoxId;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;
    if (amount <= 0 || _cashBoxId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل المبلغ واختر الخزينة'), backgroundColor: AppColors.danger),
      );
      return;
    }
    context.read<FinanceRepository>().addTxn(FinanceTxn(
          id: newId(),
          date: _date,
          type: widget.type,
          amount: amount,
          cashBoxId: _cashBoxId!,
          category: widget.category,
          driverId: widget.driverId,
          description: _desc.text.trim(),
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final boxes = context.watch<FinanceRepository>().cashBoxes;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'المبلغ', suffixText: 'ج.م'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _cashBoxId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'الخزينة (تخرج منها النقود)'),
              items: [for (final b in boxes) DropdownMenuItem(value: b.id, child: Text(b.name))],
              onChanged: (v) => setState(() => _cashBoxId = v),
            ),
            const SizedBox(height: 12),
            _DateField(date: _date, onPick: (d) => setState(() => _date = d)),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              decoration: const InputDecoration(labelText: 'البيان / ملاحظات'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}

/// حوار تسجيل إجازة
class _LeaveDialog extends StatefulWidget {
  const _LeaveDialog({required this.driverId});
  final String driverId;

  @override
  State<_LeaveDialog> createState() => _LeaveDialogState();
}

class _LeaveDialogState extends State<_LeaveDialog> {
  final _reason = TextEditingController();
  DateTime _from = DateTime.now();
  DateTime _to = DateTime.now();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _save() {
    if (_to.isBefore(_from)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تاريخ النهاية قبل البداية'), backgroundColor: AppColors.danger),
      );
      return;
    }
    context.read<DriverRepository>().addLeave(DriverLeave(
          id: newId(),
          driverId: widget.driverId,
          fromDate: _from,
          toDate: _to,
          reason: _reason.text.trim(),
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تسجيل إجازة'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: _DateField(date: _from, label: 'من', onPick: (d) => setState(() => _from = d))),
                const SizedBox(width: 12),
                Expanded(child: _DateField(date: _to, label: 'إلى', onPick: (d) => setState(() => _to = d))),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              decoration: const InputDecoration(labelText: 'السبب / ملاحظات'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('حفظ')),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.onPick, this.label = 'التاريخ'});
  final DateTime date;
  final ValueChanged<DateTime> onPick;
  final String label;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final d = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2020),
          lastDate: DateTime(2035),
        );
        if (d != null) onPick(d);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Row(
          children: [
            const Icon(Icons.event_outlined, size: 18, color: AppColors.muted),
            const SizedBox(width: 8),
            Text(dateStr(date)),
          ],
        ),
      ),
    );
  }
}
