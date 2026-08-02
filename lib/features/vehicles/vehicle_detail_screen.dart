import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'vehicle_export.dart';

/// صفحة ملف المركبة: كل نقلاتها مع النولون والتكلفة والسولار والمصاريف.
class VehicleDetailScreen extends StatelessWidget {
  const VehicleDetailScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    final vehicle = context.watch<VehicleRepository>().byId(vehicleId);
    if (vehicle == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('المركبة غير موجودة')));
    }
    final fin = context.watch<FinanceRepository>();
    final trips = [...context.watch<WaybillRepository>().forVehicle(vehicleId)]
      ..sort((a, b) => b.date.compareTo(a.date));
    final vehicleTxns = fin.transactions.where((t) => t.vehicleId == vehicleId).toList();
    final report = VehicleReport(vehicle: vehicle, trips: trips, vehicleTxns: vehicleTxns);

    return Scaffold(
      appBar: AppBar(
        title: Text(vehicle.plateNumber),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share_outlined),
            tooltip: 'تصدير',
            onSelected: (v) async {
              final path = v == 'pdf'
                  ? await saveVehiclePdf(report)
                  : await exportVehicleExcel(report);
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
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HeaderCard(report: report),
          const SizedBox(height: 16),
          const SectionLabel('النقلات', icon: Icons.local_shipping_outlined),
          if (trips.isEmpty)
            const AppCard(child: Center(child: Text('لا توجد نقلات لهذه المركبة', style: TextStyle(color: AppColors.muted))))
          else
            for (final w in trips) ...[
              _TripCard(waybill: w, report: report),
              const SizedBox(height: 12),
            ],
          if (report.generalExpenses.isNotEmpty) ...[
            const SizedBox(height: 8),
            const SectionLabel('مصاريف عامة على المركبة', icon: Icons.build_outlined),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final t in report.generalExpenses)
                    ListTile(
                      dense: true,
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.bg,
                        child: Icon(Icons.receipt_long_outlined, color: AppColors.danger, size: 20),
                      ),
                      title: Text(t.description.isNotEmpty ? t.description : (t.category?.label ?? 'مصروف'),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      subtitle: Text('${t.category?.label ?? ''} • ${dateStr(t.date)}',
                          style: const TextStyle(fontSize: 11)),
                      trailing: Text(money(t.amount),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.danger, fontSize: 13)),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.report});
  final VehicleReport report;

  @override
  Widget build(BuildContext context) {
    final v = report.vehicle;
    final owned = v.ownership == VehicleOwnership.owned;
    return Container(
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
                child: Icon(Icons.local_shipping, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.plateNumber,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (v.vehicleType.isNotEmpty) v.vehicleType,
                        v.ownership.label,
                        if (!owned && v.ownerName.isNotEmpty) v.ownerName,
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
              _HeaderStat(label: 'النقلات', value: '${report.trips.length}'),
              _HeaderStat(label: 'إجمالي النولون', value: money(report.totalFreight)),
              _HeaderStat(label: 'تكلفة المركبة', value: money(report.totalCost)),
              _HeaderStat(label: 'المصاريف', value: money(report.totalExpenses)),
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
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        ],
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.waybill, required this.report});
  final Waybill waybill;
  final VehicleReport report;

  @override
  Widget build(BuildContext context) {
    final w = waybill;
    final f = report.figuresOf(w.id);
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Fig(label: 'النولون', value: money(w.freightPrice), color: AppColors.navy),
              _Fig(label: 'تكلفة المركبة', value: money(w.vehicleCost), color: AppColors.warning),
              _Fig(label: 'السولار', value: money(f.fuel), color: AppColors.danger),
              if (f.other > 0) _Fig(label: 'مصاريف', value: money(f.other), color: AppColors.danger),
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
