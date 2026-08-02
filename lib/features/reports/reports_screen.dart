import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

/// شاشة التقارير المستقلة — تُبنى لتستوعب تقارير إضافية لاحقًا.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fin = context.watch<FinanceRepository>();
    final vehicles = context.watch<VehicleRepository>();
    final drivers = context.watch<DriverRepository>();
    final waybills = context.watch<WaybillRepository>().items;
    final active = waybills.where((w) => w.status != WaybillStatus.cancelled).toList();
    final txns = fin.transactions;

    // 1) التدفق النقدي
    var inflow = 0.0, outflow = 0.0;
    for (final t in txns) {
      if (t.type == CashTxnType.transfer) continue;
      if (t.type.isInflow) {
        inflow += t.amount;
      } else {
        outflow += t.amount;
      }
    }

    // 2) ربحية النقلات
    final totalFreight = active.fold<double>(0, (s, w) => s + w.freightPrice);
    final totalTripCost =
        active.fold<double>(0, (s, w) => s + w.vehicleCost + w.tollFee + w.driverTip);
    final totalProfit = active.fold<double>(0, (s, w) => s + w.profit);

    // 3) تقرير المركبات
    final vehicleRows = <List<String>>[];
    for (final v in vehicles.items) {
      final trips = active.where((w) => w.vehicleId == v.id).toList();
      final expTagged = txns
          .where((t) => t.type == CashTxnType.expense && t.vehicleId == v.id)
          .fold<double>(0, (s, t) => s + t.amount);
      if (trips.isEmpty && expTagged == 0) continue;
      final freight = trips.fold<double>(0, (s, w) => s + w.freightPrice);
      final tripCost = trips.fold<double>(0, (s, w) => s + w.vehicleCost);
      final net = freight - tripCost - expTagged;
      vehicleRows.add([
        v.vehicleType.isNotEmpty ? '${v.plateNumber} (${v.vehicleType})' : v.plateNumber,
        '${trips.length}',
        money(freight),
        money(tripCost + expTagged),
        money(net),
      ]);
    }

    // 4) كشف حساب السائقين
    final driverRows = <List<String>>[];
    for (final d in drivers.items) {
      final given = txns
          .where((t) => t.type == CashTxnType.custodyGiven && t.driverId == d.id)
          .fold<double>(0, (s, t) => s + t.amount);
      final returned = txns
          .where((t) => t.type == CashTxnType.custodyReturned && t.driverId == d.id)
          .fold<double>(0, (s, t) => s + t.amount);
      final exp = txns
          .where((t) => t.type == CashTxnType.expense && t.driverId == d.id)
          .fold<double>(0, (s, t) => s + t.amount);
      if (given == 0 && returned == 0 && exp == 0) continue;
      final balance = given - returned - exp;
      driverRows.add([
        d.name,
        money(given),
        money(returned),
        money(exp),
        money(balance),
      ]);
    }

    return Column(
      children: [
        _Header(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // التدفق النقدي
              const SectionLabel('التدفق النقدي', icon: Icons.sync_alt_outlined),
              Row(
                children: [
                  Expanded(child: _StatMini(label: 'إجمالي الداخل', value: money(inflow), color: AppColors.success)),
                  const SizedBox(width: 10),
                  Expanded(child: _StatMini(label: 'إجمالي الخارج', value: money(outflow), color: AppColors.danger)),
                  const SizedBox(width: 10),
                  Expanded(child: _StatMini(label: 'الصافي', value: money(inflow - outflow), color: AppColors.navy)),
                ],
              ),
              const SizedBox(height: 20),
              // ربحية النقلات
              const SectionLabel('ربحية النقلات', icon: Icons.trending_up_outlined),
              Row(
                children: [
                  Expanded(child: _StatMini(label: 'إجمالي النولون', value: money(totalFreight), color: AppColors.navy)),
                  const SizedBox(width: 10),
                  Expanded(child: _StatMini(label: 'إجمالي التكاليف', value: money(totalTripCost), color: AppColors.danger)),
                  const SizedBox(width: 10),
                  Expanded(child: _StatMini(label: 'صافي الربح', value: money(totalProfit), color: AppColors.success)),
                ],
              ),
              const SizedBox(height: 20),
              // تقرير المركبات
              const SectionLabel('تقرير المركبات', icon: Icons.local_shipping_outlined),
              _ReportTable(
                headers: const ['المركبة', 'نقلات', 'النولون', 'التكاليف', 'الصافي'],
                rows: vehicleRows,
                emptyMessage: 'لا توجد بيانات مركبات',
              ),
              const SizedBox(height: 20),
              // كشف حساب السائقين
              const SectionLabel('كشف حساب السائقين', icon: Icons.badge_outlined),
              _ReportTable(
                headers: const ['السائق', 'عهدة مسلّمة', 'مستردة', 'مصاريف', 'الرصيد'],
                rows: driverRows,
                emptyMessage: 'لا توجد حركات عهدة أو مصاريف على السائقين',
                hint: 'الرصيد = المسلّم − المسترد − المصاريف المحمّلة على السائق',
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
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
        children: const [
          Icon(Icons.insert_chart_outlined, color: AppColors.navy),
          SizedBox(width: 10),
          Text('التقارير',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
        ],
      ),
    );
  }
}

class _StatMini extends StatelessWidget {
  const _StatMini({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: color)),
          ),
        ],
      ),
    );
  }
}

class _ReportTable extends StatelessWidget {
  const _ReportTable({
    required this.headers,
    required this.rows,
    required this.emptyMessage,
    this.hint,
  });
  final List<String> headers;
  final List<List<String>> rows;
  final String emptyMessage;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return AppCard(child: Center(child: Text(emptyMessage, style: const TextStyle(color: AppColors.muted))));
    }
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          _row(headers, header: true),
          const Divider(height: 14),
          for (var i = 0; i < rows.length; i++) ...[
            _row(rows[i]),
            if (i != rows.length - 1) const Divider(height: 14),
          ],
          if (hint != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.info_outline, size: 14, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(child: Text(hint!, style: const TextStyle(fontSize: 11, color: AppColors.muted))),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(List<String> cells, {bool header = false}) {
    final style = header
        ? const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.navy)
        : const TextStyle(fontSize: 12.5);
    return Row(
      children: [
        for (var i = 0; i < cells.length; i++)
          Expanded(
            flex: i == 0 ? 3 : 2,
            child: Text(
              cells[i],
              style: style,
              textAlign: i == 0 ? TextAlign.start : TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}
