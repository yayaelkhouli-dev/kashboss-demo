import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/mock/mock_repositories.dart';
import '../../data/repositories.dart';

class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          Material(
            color: AppColors.surface,
            child: const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColors.navy,
              unselectedLabelColor: AppColors.muted,
              indicatorColor: AppColors.teal,
              labelStyle: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700),
              tabs: [
                Tab(text: 'الخزائن', icon: Icon(Icons.account_balance_wallet_outlined)),
                Tab(text: 'المصاريف', icon: Icon(Icons.receipt_long_outlined)),
                Tab(text: 'العهد', icon: Icon(Icons.handshake_outlined)),
                Tab(text: 'الشيكات', icon: Icon(Icons.receipt_outlined)),
                Tab(text: 'النقل بالغير', icon: Icon(Icons.local_shipping_outlined)),
              ],
            ),
          ),
          const Divider(height: 1),
          const Expanded(
            child: TabBarView(
              children: [
                _CashBoxesTab(),
                _ExpensesTab(),
                _CustodyTab(),
                _ChecksTab(),
                _OwnerPayablesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================ تبويب الخزائن ============================

class _CashBoxesTab extends StatelessWidget {
  const _CashBoxesTab();

  @override
  Widget build(BuildContext context) {
    final fin = context.watch<FinanceRepository>();
    final drivers = context.watch<DriverRepository>();
    final boxes = fin.cashBoxes;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // إجمالي الأرصدة
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.navy, AppColors.blue],
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.savings_outlined, color: Colors.white70, size: 34),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('إجمالي الأرصدة',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  Text(money(fin.totalBalance),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800, fontSize: 24)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // أزرار سريعة
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: () => _openTxn(context, CashTxnType.income),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('تحصيل'),
            ),
            OutlinedButton.icon(
              onPressed: () => _openTxn(context, CashTxnType.expense),
              icon: const Icon(Icons.remove, size: 18),
              label: const Text('مصروف'),
            ),
            OutlinedButton.icon(
              onPressed: () => _openTxn(context, CashTxnType.capital),
              icon: const Icon(Icons.savings_outlined, size: 18),
              label: const Text('إيداع رأس مال'),
            ),
            OutlinedButton.icon(
              onPressed: () => showDialog(context: context, builder: (_) => const _TransferDialog()),
              icon: const Icon(Icons.swap_horiz, size: 18),
              label: const Text('تحويل بين الخزائن'),
            ),
            OutlinedButton.icon(
              onPressed: () => showDialog(context: context, builder: (_) => const _AddCashBoxDialog()),
              icon: const Icon(Icons.add_business_outlined, size: 18),
              label: const Text('خزينة جديدة'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        // بطاقات الخزائن
        GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width >= 900 ? 3 : 1,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.4,
          children: [
            for (final b in boxes)
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (b.isBank ? AppColors.blue : AppColors.teal).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(b.isBank ? Icons.account_balance_outlined : Icons.point_of_sale_outlined,
                          color: b.isBank ? AppColors.blue : AppColors.teal),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.name,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Text(money(fin.balanceOf(b.id)),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 17, color: AppColors.navy)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        const SectionLabel('آخر الحركات', icon: Icons.history_outlined),
        if (fin.transactions.isEmpty)
          const AppCard(child: Center(child: Text('لا يوجد حركات', style: TextStyle(color: AppColors.muted))))
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final t in fin.transactions.take(20))
                  _TxnTile(txn: t, fin: fin, drivers: drivers),
              ],
            ),
          ),
        const SizedBox(height: 30),
      ],
    );
  }

  void _openTxn(BuildContext context, CashTxnType type) {
    showDialog(context: context, builder: (_) => _TxnDialog(type: type));
  }
}

// ============================ تبويب المصاريف ============================

class _ExpensesTab extends StatelessWidget {
  const _ExpensesTab();

  @override
  Widget build(BuildContext context) {
    final fin = context.watch<FinanceRepository>();
    final drivers = context.watch<DriverRepository>();
    final expenses = fin.transactions.where((t) => t.type == CashTxnType.expense).toList();

    // إجماليات حسب البند
    final byCat = <ExpenseCategory, double>{};
    for (final e in expenses) {
      final c = e.category ?? ExpenseCategory.other;
      byCat[c] = (byCat[c] ?? 0) + e.amount;
    }
    final total = expenses.fold<double>(0, (s, e) => s + e.amount);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: AppColors.surface,
          child: Row(
            children: [
              const Text('إجمالي المصاريف: ', style: TextStyle(color: AppColors.muted)),
              Text(money(total),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.danger)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => showDialog(
                    context: context, builder: (_) => _TxnDialog(type: CashTxnType.expense)),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('مصروف جديد'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: expenses.isEmpty
              ? EmptyState(
                  icon: Icons.receipt_long_outlined,
                  message: 'لا يوجد مصاريف بعد',
                  action: FilledButton.icon(
                    onPressed: () => showDialog(
                        context: context, builder: (_) => _TxnDialog(type: CashTxnType.expense)),
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة مصروف'),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (byCat.isNotEmpty) ...[
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final e in byCat.entries)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.line),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(e.key.label,
                                      style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                                  const SizedBox(height: 2),
                                  Text(money(e.value),
                                      style: const TextStyle(fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final t in expenses) _TxnTile(txn: t, fin: fin, drivers: drivers),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

// ============================ تبويب العهد ============================

class _CustodyTab extends StatelessWidget {
  const _CustodyTab();

  @override
  Widget build(BuildContext context) {
    final fin = context.watch<FinanceRepository>();
    final drivers = context.watch<DriverRepository>();
    final custodies = fin.openCustodies;
    final custodyTxns = fin.transactions
        .where((t) => t.type == CashTxnType.custodyGiven || t.type == CashTxnType.custodyReturned)
        .toList();
    final totalOut = custodies.values.fold<double>(0, (s, v) => s + v);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: AppColors.surface,
          child: Row(
            children: [
              const Text('عهد مفتوحة: ', style: TextStyle(color: AppColors.muted)),
              Text(money(totalOut),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.warning)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => showDialog(
                    context: context, builder: (_) => _TxnDialog(type: CashTxnType.custodyGiven)),
                icon: const Icon(Icons.upload_outlined, size: 18),
                label: const Text('تسليم عهدة'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => showDialog(
                    context: context, builder: (_) => _TxnDialog(type: CashTxnType.custodyReturned)),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('استلام عهدة'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SectionLabel('عهدة السائقين', icon: Icons.badge_outlined),
              if (custodies.isEmpty)
                const AppCard(child: Center(child: Text('لا يوجد عهد مفتوحة', style: TextStyle(color: AppColors.muted))))
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final entry in custodies.entries)
                        ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.bg,
                            child: Icon(Icons.person, color: AppColors.navy),
                          ),
                          title: Text(drivers.byId(entry.key)?.name ?? 'سائق',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: const Text('عهدة مفتوحة'),
                          trailing: Text(money(entry.value),
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: entry.value >= 0 ? AppColors.warning : AppColors.success)),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              const SectionLabel('حركات العهد', icon: Icons.history_outlined),
              if (custodyTxns.isEmpty)
                const AppCard(child: Center(child: Text('لا يوجد حركات', style: TextStyle(color: AppColors.muted))))
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final t in custodyTxns) _TxnTile(txn: t, fin: fin, drivers: drivers),
                    ],
                  ),
                ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================ عنصر عرض الحركة ============================

class _TxnTile extends StatelessWidget {
  const _TxnTile({required this.txn, required this.fin, required this.drivers});
  final FinanceTxn txn;
  final FinanceRepository fin;
  final DriverRepository drivers;

  @override
  Widget build(BuildContext context) {
    final isTransfer = txn.type == CashTxnType.transfer;
    final inflow = txn.type.isInflow;
    final color = isTransfer ? AppColors.blue : (inflow ? AppColors.success : AppColors.danger);
    final icon = switch (txn.type) {
      CashTxnType.income => Icons.arrow_downward,
      CashTxnType.capital => Icons.savings_outlined,
      CashTxnType.expense => Icons.arrow_upward,
      CashTxnType.ownerPayment => Icons.local_shipping_outlined,
      CashTxnType.advance => Icons.request_quote_outlined,
      CashTxnType.custodyGiven => Icons.upload_outlined,
      CashTxnType.custodyReturned => Icons.download_outlined,
      CashTxnType.transfer => Icons.swap_horiz,
    };
    final sign = isTransfer ? '' : (inflow ? '+ ' : '- ');

    final boxName = fin.cashBoxById(txn.cashBoxId)?.name ?? '';
    final subParts = <String>[
      txn.type.label,
      if (txn.category != null) txn.category!.label,
      if (txn.partyName.isNotEmpty) txn.partyName,
      if (txn.driverId != null) drivers.byId(txn.driverId!)?.name ?? '',
      if (isTransfer) '${fin.cashBoxById(txn.cashBoxId)?.name ?? ''} ← ${fin.cashBoxById(txn.toCashBoxId ?? '')?.name ?? ''}'
      else boxName,
    ];

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        txn.description.isNotEmpty ? txn.description : txn.type.label,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text('${subParts.where((s) => s.isNotEmpty).join(' • ')} • ${dateStr(txn.date)}',
          style: const TextStyle(fontSize: 11)),
      trailing: Text('$sign${money(txn.amount)}',
          style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 14)),
    );
  }
}

// ============================ الحوارات ============================

/// حوار موحّد للتحصيل / المصروف / تسليم عهدة / استلام عهدة
class _TxnDialog extends StatefulWidget {
  const _TxnDialog({required this.type});
  final CashTxnType type;

  @override
  State<_TxnDialog> createState() => _TxnDialogState();
}

class _TxnDialogState extends State<_TxnDialog> {
  final _amount = TextEditingController();
  final _desc = TextEditingController();
  String? _cashBoxId;
  String? _driverId;
  String? _vehicleId;
  ExpenseCategory _category = ExpenseCategory.fuel;
  DateTime _date = DateTime.now();

  bool get isExpense => widget.type == CashTxnType.expense;
  bool get isCustody =>
      widget.type == CashTxnType.custodyGiven || widget.type == CashTxnType.custodyReturned;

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
    if (isCustody && _driverId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر السائق'), backgroundColor: AppColors.danger),
      );
      return;
    }
    context.read<FinanceRepository>().addTxn(FinanceTxn(
          id: newId(),
          date: _date,
          type: widget.type,
          amount: amount,
          cashBoxId: _cashBoxId!,
          category: isExpense ? _category : null,
          driverId: isCustody ? _driverId : (isExpense ? _driverId : null),
          vehicleId: isExpense ? _vehicleId : null,
          description: _desc.text.trim(),
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final boxes = context.watch<FinanceRepository>().cashBoxes;
    final drivers = context.watch<DriverRepository>().items;
    final vehicles = context.watch<VehicleRepository>().items;
    final title = switch (widget.type) {
      CashTxnType.income => 'تسجيل تحصيل',
      CashTxnType.capital => 'إيداع رأس مال',
      CashTxnType.expense => 'تسجيل مصروف',
      CashTxnType.ownerPayment => 'دفعة لمالك مركبة',
      CashTxnType.advance => 'تسجيل سلفة',
      CashTxnType.custodyGiven => 'تسليم عهدة',
      CashTxnType.custodyReturned => 'استلام عهدة',
      CashTxnType.transfer => 'تحويل',
    };
    final boxLabel = widget.type.isInflow
        ? 'الخزينة (تدخل إليها النقود)'
        : 'الخزينة (تخرج منها النقود)';

    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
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
              if (isExpense) ...[
                DropdownButtonFormField<ExpenseCategory>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'بند المصروف'),
                  items: [
                    for (final c in ExpenseCategory.values)
                      DropdownMenuItem(value: c, child: Text(c.label)),
                  ],
                  onChanged: (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: 12),
                // تحميل المصروف على مركبة (اختياري) — لتقارير المركبة لاحقًا
                DropdownButtonFormField<String?>(
                  initialValue: _vehicleId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'تحميل على مركبة (اختياري)'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('— بدون تحميل —')),
                    for (final v in vehicles)
                      DropdownMenuItem(
                        value: v.id,
                        child: Text(v.vehicleType.isNotEmpty
                            ? '${v.plateNumber} (${v.vehicleType})'
                            : v.plateNumber),
                      ),
                  ],
                  onChanged: (v) => setState(() => _vehicleId = v),
                ),
                const SizedBox(height: 12),
                // تحميل المصروف على سائق (اختياري) — لتقارير السائق لاحقًا
                DropdownButtonFormField<String?>(
                  initialValue: _driverId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'تحميل على سائق (اختياري)'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('— بدون تحميل —')),
                    for (final d in drivers)
                      DropdownMenuItem(value: d.id, child: Text(d.name)),
                  ],
                  onChanged: (v) => setState(() => _driverId = v),
                ),
                const SizedBox(height: 12),
              ],
              if (isCustody) ...[
                DropdownButtonFormField<String>(
                  initialValue: _driverId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'السائق'),
                  items: [
                    for (final d in drivers) DropdownMenuItem(value: d.id, child: Text(d.name)),
                  ],
                  onChanged: (v) => setState(() => _driverId = v),
                ),
                const SizedBox(height: 12),
              ],
              DropdownButtonFormField<String>(
                initialValue: _cashBoxId,
                isExpanded: true,
                decoration: InputDecoration(labelText: boxLabel),
                items: [
                  for (final b in boxes) DropdownMenuItem(value: b.id, child: Text(b.name)),
                ],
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

class _TransferDialog extends StatefulWidget {
  const _TransferDialog();
  @override
  State<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<_TransferDialog> {
  final _amount = TextEditingController();
  final _desc = TextEditingController();
  String? _fromId;
  String? _toId;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;
    if (amount <= 0 || _fromId == null || _toId == null || _fromId == _toId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اختر خزينتين مختلفتين وأدخل المبلغ'), backgroundColor: AppColors.danger),
      );
      return;
    }
    context.read<FinanceRepository>().addTxn(FinanceTxn(
          id: newId(),
          date: _date,
          type: CashTxnType.transfer,
          amount: amount,
          cashBoxId: _fromId!,
          toCashBoxId: _toId!,
          description: _desc.text.trim(),
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final boxes = context.watch<FinanceRepository>().cashBoxes;
    return AlertDialog(
      title: const Text('تحويل بين الخزائن'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المبلغ', suffixText: 'ج.م'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _fromId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'من خزينة'),
              items: [for (final b in boxes) DropdownMenuItem(value: b.id, child: Text(b.name))],
              onChanged: (v) => setState(() => _fromId = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _toId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'إلى خزينة'),
              items: [for (final b in boxes) DropdownMenuItem(value: b.id, child: Text(b.name))],
              onChanged: (v) => setState(() => _toId = v),
            ),
            const SizedBox(height: 12),
            _DateField(date: _date, onPick: (d) => setState(() => _date = d)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: _save, child: const Text('تحويل')),
      ],
    );
  }
}

class _AddCashBoxDialog extends StatefulWidget {
  const _AddCashBoxDialog();
  @override
  State<_AddCashBoxDialog> createState() => _AddCashBoxDialogState();
}

class _AddCashBoxDialogState extends State<_AddCashBoxDialog> {
  final _name = TextEditingController();
  final _opening = TextEditingController(text: '0');
  bool _isBank = false;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) return;
    context.read<FinanceRepository>().addCashBox(CashBox(
          id: newId(),
          name: _name.text.trim(),
          isBank: _isBank,
          openingBalance: double.tryParse(_opening.text.trim().replaceAll(',', '')) ?? 0,
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('خزينة جديدة'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'اسم الخزينة'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _opening,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الرصيد الافتتاحي', suffixText: 'ج.م'),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              value: _isBank,
              onChanged: (v) => setState(() => _isBank = v),
              title: const Text('حساب بنكي'),
              contentPadding: EdgeInsets.zero,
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

// ============================ تبويب الشيكات ============================

class _ChecksTab extends StatelessWidget {
  const _ChecksTab();

  @override
  Widget build(BuildContext context) {
    final fin = context.watch<FinanceRepository>();
    final checks = fin.checks;
    final now = DateTime.now();

    double sumPending(CheckDirection dir) => checks
        .where((c) => c.direction == dir && c.status == CheckStatus.pending)
        .fold<double>(0, (s, c) => s + c.amount);
    final incomingDue = sumPending(CheckDirection.incoming);
    final outgoingDue = sumPending(CheckDirection.outgoing);
    final overdue = checks
        .where((c) => c.status == CheckStatus.pending && c.dueDate.isBefore(now))
        .length;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: AppColors.surface,
          child: Row(
            children: [
              const Text('الشيكات', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => showDialog(context: context, builder: (_) => const _CheckDialog()),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('شيك جديد'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: checks.isEmpty
              ? EmptyState(
                  icon: Icons.receipt_outlined,
                  message: 'لا توجد شيكات مسجّلة',
                  action: FilledButton.icon(
                    onPressed: () => showDialog(context: context, builder: (_) => const _CheckDialog()),
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة شيك'),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _SummaryPill(label: 'واردة مستحقة', value: money(incomingDue), color: AppColors.success),
                        _SummaryPill(label: 'صادرة مستحقة', value: money(outgoingDue), color: AppColors.danger),
                        if (overdue > 0)
                          _SummaryPill(label: 'شيكات متأخرة', value: '$overdue', color: AppColors.warning),
                      ],
                    ),
                    const SizedBox(height: 16),
                    for (final c in checks) ...[
                      _CheckTile(check: c, now: now),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 20),
                  ],
                ),
        ),
      ],
    );
  }
}

class _CheckTile extends StatelessWidget {
  const _CheckTile({required this.check, required this.now});
  final Check check;
  final DateTime now;

  void _clear(BuildContext context) {
    final fin = context.read<FinanceRepository>();
    final isIncoming = check.direction == CheckDirection.incoming;
    fin.addTxn(FinanceTxn(
      id: newId(),
      date: DateTime.now(),
      type: isIncoming ? CashTxnType.income : CashTxnType.expense,
      amount: check.amount,
      cashBoxId: check.cashBoxId,
      category: isIncoming ? null : ExpenseCategory.other,
      partyName: check.partyName,
      description: '${isIncoming ? 'تحصيل' : 'صرف'} شيك رقم ${check.number}',
    ));
    fin.updateCheck(check.copyWith(status: CheckStatus.cleared));
  }

  @override
  Widget build(BuildContext context) {
    final isIncoming = check.direction == CheckDirection.incoming;
    final pending = check.status == CheckStatus.pending;
    final overdue = pending && check.dueDate.isBefore(now);
    final dirColor = isIncoming ? AppColors.success : AppColors.danger;
    final statusColor = switch (check.status) {
      CheckStatus.pending => overdue ? AppColors.danger : AppColors.warning,
      CheckStatus.cleared => AppColors.success,
      CheckStatus.bounced => AppColors.danger,
    };

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: dirColor.withValues(alpha: 0.12),
            child: Icon(isIncoming ? Icons.south_west : Icons.north_east, color: dirColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusChip(check.direction.label, color: dirColor),
                    const SizedBox(width: 8),
                    Text('شيك ${check.number}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (check.partyName.isNotEmpty) _meta(Icons.person_outline, check.partyName),
                    if (check.bankName.isNotEmpty) _meta(Icons.account_balance_outlined, check.bankName),
                    _meta(Icons.event_outlined, 'الاستحقاق: ${dateStr(check.dueDate)}'),
                    StatusChip(overdue ? 'متأخر' : check.status.label, color: statusColor),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(money(check.amount),
                  style: TextStyle(fontWeight: FontWeight.w800, color: dirColor, fontSize: 15)),
              if (pending)
                PopupMenuButton<String>(
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'clear', child: Text(isIncoming ? 'تسجيل التحصيل' : 'تسجيل الصرف')),
                    const PopupMenuItem(value: 'bounce', child: Text('تحديد كمرتجع')),
                    const PopupMenuItem(value: 'delete', child: Text('حذف')),
                  ],
                  onSelected: (v) {
                    final fin = context.read<FinanceRepository>();
                    if (v == 'clear') _clear(context);
                    if (v == 'bounce') fin.updateCheck(check.copyWith(status: CheckStatus.bounced));
                    if (v == 'delete') fin.deleteCheck(check.id);
                  },
                )
              else
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.muted),
                  onPressed: () => context.read<FinanceRepository>().deleteCheck(check.id),
                ),
            ],
          ),
        ],
      ),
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
}

class _CheckDialog extends StatefulWidget {
  const _CheckDialog();
  @override
  State<_CheckDialog> createState() => _CheckDialogState();
}

class _CheckDialogState extends State<_CheckDialog> {
  final _number = TextEditingController();
  final _bank = TextEditingController();
  final _party = TextEditingController();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  CheckDirection _direction = CheckDirection.incoming;
  String? _cashBoxId;
  DateTime _issue = DateTime.now();
  DateTime _due = DateTime.now().add(const Duration(days: 15));

  @override
  void dispose() {
    for (final c in [_number, _bank, _party, _amount, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '')) ?? 0;
    if (amount <= 0 || _number.text.trim().isEmpty || _cashBoxId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل رقم الشيك والمبلغ واختر الخزينة'), backgroundColor: AppColors.danger),
      );
      return;
    }
    context.read<FinanceRepository>().addCheck(Check(
          id: newId(),
          direction: _direction,
          number: _number.text.trim(),
          bankName: _bank.text.trim(),
          partyName: _party.text.trim(),
          amount: amount,
          issueDate: _issue,
          dueDate: _due,
          cashBoxId: _cashBoxId!,
          notes: _notes.text.trim(),
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final boxes = context.watch<FinanceRepository>().cashBoxes;
    final isIncoming = _direction == CheckDirection.incoming;
    return AlertDialog(
      title: const Text('شيك جديد'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<CheckDirection>(
                segments: const [
                  ButtonSegment(value: CheckDirection.incoming, label: Text('وارد'), icon: Icon(Icons.south_west)),
                  ButtonSegment(value: CheckDirection.outgoing, label: Text('صادر'), icon: Icon(Icons.north_east)),
                ],
                selected: {_direction},
                onSelectionChanged: (s) => setState(() => _direction = s.first),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _number,
                      decoration: const InputDecoration(labelText: 'رقم الشيك'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _amount,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'المبلغ', suffixText: 'ج.م'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _party,
                decoration: InputDecoration(labelText: isIncoming ? 'الساحب (العميل)' : 'المستفيد'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bank,
                decoration: const InputDecoration(labelText: 'اسم البنك'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _DateField(date: _issue, label: 'تاريخ التحرير', onPick: (d) => setState(() => _issue = d))),
                  const SizedBox(width: 12),
                  Expanded(child: _DateField(date: _due, label: 'تاريخ الاستحقاق', onPick: (d) => setState(() => _due = d))),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _cashBoxId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'الخزينة / البنك المرتبط'),
                items: [for (final b in boxes) DropdownMenuItem(value: b.id, child: Text(b.name))],
                onChanged: (v) => setState(() => _cashBoxId = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                decoration: const InputDecoration(labelText: 'ملاحظات'),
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

// ============================ تبويب النقل بالغير ============================

class _OwnerPayablesTab extends StatelessWidget {
  const _OwnerPayablesTab();

  @override
  Widget build(BuildContext context) {
    final fin = context.watch<FinanceRepository>();
    final vehicles = context.watch<VehicleRepository>();
    final waybills = context.watch<WaybillRepository>().items;

    // إجمالي المستحق لكل مالك = مجموع تكلفة المركبة في نقلاته (نقل بالغير)
    final owed = <String, double>{};
    for (final w in waybills) {
      if (w.status == WaybillStatus.cancelled || w.vehicleId == null) continue;
      final v = vehicles.byId(w.vehicleId!);
      if (v == null || v.ownership != VehicleOwnership.subcontracted) continue;
      final owner = v.ownerName.trim();
      if (owner.isEmpty) continue;
      owed[owner] = (owed[owner] ?? 0) + w.vehicleCost;
    }
    // ضمّ كل ملّاك النقل بالغير حتى لو لا مستحق حالي
    final owners = <String>{
      ...owed.keys,
      for (final v in vehicles.items)
        if (v.ownership == VehicleOwnership.subcontracted && v.ownerName.trim().isNotEmpty)
          v.ownerName.trim(),
    }.toList()
      ..sort();

    final rows = [
      for (final o in owners)
        (name: o, owed: owed[o] ?? 0, paid: fin.paidToOwner(o)),
    ];
    final totalOutstanding =
        rows.fold<double>(0, (s, r) => s + (r.owed - r.paid));
    final payments =
        fin.transactions.where((t) => t.type == CashTxnType.ownerPayment).toList();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: AppColors.surface,
          child: Row(
            children: [
              const Text('إجمالي المستحق للملّاك: ', style: TextStyle(color: AppColors.muted)),
              Text(money(totalOutstanding),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.warning)),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: owners.isEmpty
              ? const EmptyState(
                  icon: Icons.local_shipping_outlined,
                  message: 'لا يوجد ملّاك نقل بالغير مسجّلون',
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final r in rows)
                      AppCard(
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
                                  Text(r.name,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                  const SizedBox(height: 4),
                                  Text('مستحق: ${money(r.owed)}  •  مدفوع: ${money(r.paid)}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(money(r.owed - r.paid),
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: (r.owed - r.paid) > 0.01
                                            ? AppColors.warning
                                            : AppColors.success)),
                                const Text('المتبقي', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                              ],
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => showDialog(
                                context: context,
                                builder: (_) => _OwnerPaymentDialog(
                                  ownerName: r.name,
                                  suggested: (r.owed - r.paid).clamp(0, double.infinity),
                                ),
                              ),
                              child: const Text('دفع'),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    const SectionLabel('آخر المدفوعات للملّاك', icon: Icons.history_outlined),
                    if (payments.isEmpty)
                      const AppCard(
                          child: Center(child: Text('لا يوجد مدفوعات', style: TextStyle(color: AppColors.muted))))
                    else
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (final t in payments)
                              ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: AppColors.bg,
                                  child: Icon(Icons.payments_outlined, color: AppColors.danger, size: 20),
                                ),
                                title: Text(t.partyName.isNotEmpty ? t.partyName : 'مالك مركبة',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                subtitle: Text(
                                    '${t.description.isNotEmpty ? '${t.description} • ' : ''}${dateStr(t.date)}',
                                    style: const TextStyle(fontSize: 11)),
                                trailing: Text('- ${money(t.amount)}',
                                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.danger)),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                  ],
                ),
        ),
      ],
    );
  }
}

class _OwnerPaymentDialog extends StatefulWidget {
  const _OwnerPaymentDialog({required this.ownerName, this.suggested = 0});
  final String ownerName;
  final double suggested;

  @override
  State<_OwnerPaymentDialog> createState() => _OwnerPaymentDialogState();
}

class _OwnerPaymentDialogState extends State<_OwnerPaymentDialog> {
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
          type: CashTxnType.ownerPayment,
          amount: amount,
          cashBoxId: _cashBoxId!,
          partyName: widget.ownerName,
          description: _desc.text.trim(),
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final boxes = context.watch<FinanceRepository>().cashBoxes;
    return AlertDialog(
      title: Text('دفع لـ ${widget.ownerName}'),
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

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
