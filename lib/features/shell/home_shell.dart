import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../dashboard/dashboard_screen.dart';
import '../waybills/waybills_screen.dart';
import '../claims/claims_screen.dart';
import '../finance/finance_screen.dart';
import '../reports/reports_screen.dart';
import '../clients/clients_screen.dart';
import '../drivers/drivers_screen.dart';
import '../vehicles/vehicles_screen.dart';
import '../company/company_settings_screen.dart';

class _Dest {
  final String label;
  final IconData icon;
  final Widget screen;
  const _Dest(this.label, this.icon, this.screen);
}

const _destinations = <_Dest>[
  _Dest('الرئيسية', Icons.dashboard_outlined, DashboardScreen()),
  _Dest('البوليصة', Icons.receipt_long_outlined, WaybillsScreen()),
  _Dest('المطالبات', Icons.request_quote_outlined, ClaimsScreen()),
  _Dest('المالية', Icons.account_balance_wallet_outlined, FinanceScreen()),
  _Dest('التقارير', Icons.insert_chart_outlined, ReportsScreen()),
  _Dest('العملاء', Icons.business_outlined, ClientsScreen()),
  _Dest('السائقين', Icons.badge_outlined, DriversScreen()),
  _Dest('المركبات', Icons.local_shipping_outlined, VehiclesScreen()),
  _Dest('إعدادات الشركة', Icons.settings_outlined, CompanySettingsScreen()),
];

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 900;
    final isExtended = width >= 1180;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            _SideNav(
              index: _index,
              extended: isExtended,
              onSelect: (i) => setState(() => _index = i),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: _destinations[_index].screen),
          ],
        ),
      );
    }

    // موبايل
    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              const _BrandHeader(),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  children: [
                    for (var i = 0; i < _destinations.length; i++)
                      ListTile(
                        leading: Icon(_destinations[i].icon),
                        title: Text(_destinations[i].label),
                        selected: i == _index,
                        selectedColor: AppColors.navy,
                        selectedTileColor: AppColors.bg,
                        onTap: () {
                          setState(() => _index = i);
                          Navigator.pop(context);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(title: Text(_destinations[_index].label)),
      body: _destinations[_index].screen,
    );
  }
}

class _SideNav extends StatelessWidget {
  const _SideNav({required this.index, required this.extended, required this.onSelect});
  final int index;
  final bool extended;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: extended ? 250 : 82,
      color: AppColors.navy,
      child: Column(
        children: [
          _BrandHeader(compact: !extended, dark: true),
          const Divider(height: 1, color: Colors.white24),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                for (var i = 0; i < _destinations.length; i++)
                  _NavItem(
                    dest: _destinations[i],
                    selected: i == index,
                    extended: extended,
                    onTap: () => onSelect(i),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              extended ? 'كاشبوص © 2026' : '©',
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.dest,
    required this.selected,
    required this.extended,
    required this.onTap,
  });
  final _Dest dest;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final content = extended
        ? Row(
            children: [
              Icon(dest.icon, color: selected ? Colors.white : Colors.white70, size: 22),
              const SizedBox(width: 14),
              Text(
                dest.label,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ],
          )
        : Column(
            children: [
              Icon(dest.icon, color: selected ? Colors.white : Colors.white70, size: 24),
              const SizedBox(height: 4),
              Text(
                dest.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.white60,
                  fontSize: 9.5,
                ),
              ),
            ],
          );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: selected ? AppColors.teal.withValues(alpha: 0.9) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: extended ? 14 : 6,
              vertical: extended ? 13 : 10,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({this.compact = false, this.dark = false});
  final bool compact;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final color = dark ? Colors.white : AppColors.navy;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 18, vertical: 18),
      child: Row(
        mainAxisAlignment: compact ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Icon(Icons.local_shipping, color: dark ? AppColors.teal : AppColors.navy, size: 28),
          if (!compact) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('كاشبوص',
                      style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 18)),
                  Text('للنقل والشحن',
                      style: TextStyle(
                          color: dark ? Colors.white70 : AppColors.muted, fontSize: 11)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
