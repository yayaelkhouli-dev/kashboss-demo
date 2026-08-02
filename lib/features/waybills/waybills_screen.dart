import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';
import 'waybill_form_screen.dart';
import 'waybill_pdf.dart';

class WaybillsScreen extends StatelessWidget {
  const WaybillsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<WaybillRepository>();
    final clients = context.watch<ClientRepository>();
    final items = repo.items;
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: isWide
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(context),
              backgroundColor: AppColors.navy,
              icon: const Icon(Icons.add),
              label: const Text('بوليصة جديدة'),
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
                  const Text('البوليصة',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
                  const SizedBox(width: 10),
                  StatusChip('${items.length}', color: AppColors.teal),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => _openForm(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('بوليصة جديدة'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    message: 'لا يوجد بوليصة بعد',
                    action: FilledButton.icon(
                      onPressed: () => _openForm(context),
                      icon: const Icon(Icons.add),
                      label: const Text('إنشاء بوليصة'),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final w = items[i];
                      final client = clients.byId(w.clientId);
                      return _WaybillCard(
                        w: w,
                        clientName: client?.name ?? '—',
                        onTap: () => _openForm(context, waybill: w),
                        onPrint: () => _print(context, w),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _print(BuildContext context, Waybill w) {
    printWaybill(
      company: context.read<CompanyRepository>().company,
      w: w,
      client: context.read<ClientRepository>().byId(w.clientId),
      driver: w.driverId == null ? null : context.read<DriverRepository>().byId(w.driverId!),
      vehicle: w.vehicleId == null ? null : context.read<VehicleRepository>().byId(w.vehicleId!),
    );
  }

  void _openForm(BuildContext context, {Waybill? waybill}) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WaybillFormScreen(waybill: waybill)),
    );
  }
}

class _WaybillCard extends StatelessWidget {
  const _WaybillCard({
    required this.w,
    required this.clientName,
    required this.onTap,
    required this.onPrint,
  });
  final Waybill w;
  final String clientName;
  final VoidCallback onTap;
  final VoidCallback onPrint;

  Color get _statusColor => switch (w.status) {
        WaybillStatus.issued => AppColors.warning,
        WaybillStatus.delivered => AppColors.success,
        WaybillStatus.cancelled => AppColors.danger,
      };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('بوليصة',
                        style: TextStyle(color: Colors.white70, fontSize: 8)),
                    Text('${w.number}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(clientName,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                              overflow: TextOverflow.ellipsis),
                        ),
                        StatusChip(w.status.label, color: _statusColor),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.route_outlined, size: 14, color: AppColors.muted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text('${w.fromLocation}  ←  ${w.toLocation}',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted),
                              overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.event_outlined, size: 14, color: AppColors.muted),
                        const SizedBox(width: 4),
                        Text(dateStr(w.date),
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(money(w.freightPrice),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 15)),
                  if (w.remaining > 0)
                    Text('باقي ${money(w.remaining)}',
                        style: const TextStyle(fontSize: 11, color: AppColors.danger)),
                ],
              ),
              IconButton(
                onPressed: onPrint,
                icon: const Icon(Icons.print_outlined, color: AppColors.teal),
                tooltip: 'طباعة',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
