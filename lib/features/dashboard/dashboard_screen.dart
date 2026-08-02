import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/repositories.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final waybills = context.watch<WaybillRepository>().items;
    final clients = context.watch<ClientRepository>();
    final vehicles = context.watch<VehicleRepository>().items;
    final company = context.watch<CompanyRepository>().company;

    final now = DateTime.now();
    final monthWaybills = waybills.where((w) =>
        w.date.year == now.year && w.date.month == now.month && w.status != WaybillStatus.cancelled);
    final monthFreight = monthWaybills.fold<double>(0, (s, w) => s + w.freightPrice);
    final totalRemaining = waybills
        .where((w) => w.status != WaybillStatus.cancelled)
        .fold<double>(0, (s, w) => s + w.remaining);
    final monthProfit = monthWaybills.fold<double>(0, (s, w) => s + w.profit);

    final isWide = MediaQuery.of(context).size.width >= 900;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ترحيب
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.navy, AppColors.blue],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(company.name,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(company.activityLine,
                          style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(Icons.local_shipping, color: Colors.white24, size: 56),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // بطاقات الملخص
          GridView.count(
            crossAxisCount: isWide ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: isWide ? 1.7 : 1.5,
            children: [
              _StatCard(
                icon: Icons.receipt_long_outlined,
                label: 'بوليصة هذا الشهر',
                value: '${monthWaybills.length}',
                color: AppColors.teal,
              ),
              _StatCard(
                icon: Icons.payments_outlined,
                label: 'نولون هذا الشهر',
                value: money(monthFreight),
                color: AppColors.navy,
              ),
              _StatCard(
                icon: Icons.pending_actions_outlined,
                label: 'إجمالي المتبقي',
                value: money(totalRemaining),
                color: AppColors.danger,
              ),
              _StatCard(
                icon: Icons.trending_up_outlined,
                label: 'ربح هذا الشهر',
                value: money(monthProfit),
                color: AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _MiniStat(icon: Icons.business_outlined, label: 'العملاء', value: '${clients.items.length}'),
              const SizedBox(width: 14),
              _MiniStat(icon: Icons.local_shipping_outlined, label: 'المركبات', value: '${vehicles.length}'),
              const SizedBox(width: 14),
              _MiniStat(icon: Icons.receipt_outlined, label: 'إجمالي البوليصة', value: '${waybills.length}'),
            ],
          ),
          const SizedBox(height: 20),
          const SectionLabel('آخر البوليصة', icon: Icons.history_outlined),
          if (waybills.isEmpty)
            const AppCard(child: Center(child: Text('لا يوجد بوليصة بعد', style: TextStyle(color: AppColors.muted))))
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final w in waybills.take(5))
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.bg,
                        child: Text('${w.number}',
                            style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700, fontSize: 12)),
                      ),
                      title: Text(clients.byId(w.clientId)?.name ?? '—',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: Text('${w.fromLocation} ← ${w.toLocation}',
                          style: const TextStyle(fontSize: 12)),
                      trailing: Text(money(w.freightPrice),
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value, required this.color});
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: color)),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.teal, size: 22),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
