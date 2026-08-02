import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'client_export.dart';

/// صفحة ملف العميل: نفس ما يظهر في المطالبة (كل نقلاته + الإجماليات).
class ClientDetailScreen extends StatelessWidget {
  const ClientDetailScreen({super.key, required this.clientId});
  final String clientId;

  @override
  Widget build(BuildContext context) {
    final client = context.watch<ClientRepository>().byId(clientId);
    if (client == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('العميل غير موجود')));
    }
    final drivers = context.watch<DriverRepository>();
    final vehicles = context.watch<VehicleRepository>();
    final waybills = [...context.watch<WaybillRepository>().forClient(clientId)]
      ..sort((a, b) => b.date.compareTo(a.date));
    final active = waybills.where((w) => w.status != WaybillStatus.cancelled).toList();
    final claims = context.watch<ClaimRepository>().forClient(clientId);

    final trips = [
      for (final w in active)
        ClientTrip(
          w,
          w.driverId == null ? '' : (drivers.byId(w.driverId!)?.name ?? ''),
          w.vehicleId == null ? null : vehicles.byId(w.vehicleId!),
        ),
    ];
    final totalPaid = claims.fold<double>(0, (s, c) => s + c.amountPaid);
    final statement = ClientStatement(
      company: context.watch<CompanyRepository>().company,
      client: client,
      trips: trips,
      totalPaid: totalPaid,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(client.name, overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share_outlined),
            tooltip: 'تصدير',
            onSelected: (v) async {
              final path = v == 'pdf'
                  ? await saveClientPdf(statement)
                  : await exportClientExcel(statement);
              if (path != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تم حفظ الملف: $path'), backgroundColor: AppColors.success),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'pdf', child: Row(children: [
                Icon(Icons.picture_as_pdf_outlined, size: 18), SizedBox(width: 8), Text('تصدير PDF'),
              ])),
              PopupMenuItem(value: 'excel', child: Row(children: [
                Icon(Icons.table_chart_outlined, size: 18), SizedBox(width: 8), Text('تصدير Excel'),
              ])),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HeaderCard(statement: statement),
          const SizedBox(height: 16),
          const SectionLabel('النقلات', icon: Icons.receipt_long_outlined),
          if (trips.isEmpty)
            const AppCard(child: Center(child: Text('لا توجد نقلات لهذا العميل', style: TextStyle(color: AppColors.muted))))
          else
            for (final t in trips) ...[
              _TripCard(trip: t),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 8),
          const SectionLabel('المطالبات', icon: Icons.request_quote_outlined),
          if (claims.isEmpty)
            const AppCard(child: Center(child: Text('لا توجد مطالبات', style: TextStyle(color: AppColors.muted))))
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final c in claims)
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.navy,
                        child: Text('${c.number}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                      title: Text('${dateStr(c.periodFrom)} — ${dateStr(c.periodTo)}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      subtitle: Text('المطلوب: ${money(c.total)} • المتبقي: ${money(c.outstanding)}',
                          style: const TextStyle(fontSize: 11)),
                      trailing: StatusChip(c.status.label,
                          color: switch (c.status) {
                            ClaimStatus.open => AppColors.muted,
                            ClaimStatus.sent => AppColors.warning,
                            ClaimStatus.partiallyPaid => AppColors.teal,
                            ClaimStatus.paid => AppColors.success,
                          }),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.statement});
  final ClientStatement statement;

  @override
  Widget build(BuildContext context) {
    final cl = statement.client;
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
                child: Icon(Icons.business, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cl.name,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (cl.phone.isNotEmpty) cl.phone,
                        if (cl.address.isNotEmpty) cl.address,
                        'مطالبة كل ${cl.paymentCycleDays} يوم',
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
              _HeaderStat(label: 'النقلات', value: '${statement.trips.length}'),
              _HeaderStat(label: 'إجمالي النولون', value: money(statement.freightTotal)),
              _HeaderStat(label: 'المسدد', value: money(statement.totalPaid)),
              _HeaderStat(label: 'المتبقي', value: money(statement.outstanding)),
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
  const _TripCard({required this.trip});
  final ClientTrip trip;

  @override
  Widget build(BuildContext context) {
    final w = trip.w;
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
                    Text('${w.fromLocation} - ${w.toLocation}',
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
              if (trip.driverName.isNotEmpty) _meta(Icons.person_outline, trip.driverName),
              if (trip.vehicle != null) _meta(Icons.local_shipping_outlined, trip.vehicle!.plateNumber),
              if (w.cargoType.isNotEmpty) _meta(Icons.inventory_2_outlined, w.cargoType),
              if (w.weight.isNotEmpty) _meta(Icons.scale_outlined, w.weight),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Fig(label: 'الكارتة', value: money(w.tollFee), color: AppColors.warning),
              _Fig(label: 'الإكرامية', value: money(w.driverTip), color: AppColors.warning),
              _Fig(label: 'السعر', value: money(w.freightPrice), color: AppColors.navy),
              if (w.advance > 0) _Fig(label: 'المقدَّم', value: money(w.advance), color: AppColors.teal),
              _Fig(label: 'الباقي', value: money(w.remaining), color: AppColors.danger),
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
