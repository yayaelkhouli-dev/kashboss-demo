import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/repositories.dart';
import 'data/mock/mock_repositories.dart';
import 'features/auth/login_screen.dart';

void main() {
  // إنشاء المستودعات الوهمية (تُستبدل بـ Supabase لاحقًا من هنا فقط)
  final clients = MockClientRepository();
  final drivers = MockDriverRepository();
  final vehicles = MockVehicleRepository();
  final waybills = MockWaybillRepository(clients, drivers, vehicles);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CompanyRepository>(create: (_) => MockCompanyRepository()),
        ChangeNotifierProvider<ClientRepository>(create: (_) => clients),
        ChangeNotifierProvider<DriverRepository>(create: (_) => drivers),
        ChangeNotifierProvider<VehicleRepository>(create: (_) => vehicles),
        ChangeNotifierProvider<WaybillRepository>(create: (_) => waybills),
        ChangeNotifierProvider<ClaimRepository>(create: (_) => MockClaimRepository()),
        ChangeNotifierProvider<FinanceRepository>(
          create: (_) => MockFinanceRepository(drivers, waybills),
        ),
      ],
      child: const KashbossApp(),
    ),
  );
}

class KashbossApp extends StatelessWidget {
  const KashbossApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'كاشبوص للنقل والشحن',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // فرض اتجاه RTL على كامل التطبيق
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      home: const AuthGate(),
    );
  }
}
