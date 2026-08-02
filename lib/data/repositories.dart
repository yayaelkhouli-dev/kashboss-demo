/// عقود مستودعات البيانات (Repository Interfaces)
///
/// الشاشات بتتعامل مع الكلاسات المجردة دي بس — والنسخة الوهمية (mock) هي
/// اللي بتنفّذها دلوقتي. لما نوصّل الباك اند (Supabase) هنعمل نسخة تانية
/// بتنفّذ نفس العقود دي **من غير ما نلمس أي شاشة**.
library;

import 'package:flutter/foundation.dart';
import 'models.dart';

abstract class CompanyRepository extends ChangeNotifier {
  Company get company;
  Future<void> save(Company company);
}

abstract class ClientRepository extends ChangeNotifier {
  List<Client> get items;
  Client? byId(String id);
  Future<void> add(Client client);
  Future<void> update(Client client);
  Future<void> delete(String id);
}

abstract class DriverRepository extends ChangeNotifier {
  List<Driver> get items;
  Driver? byId(String id);
  Future<void> add(Driver driver);
  Future<void> update(Driver driver);
  Future<void> delete(String id);

  // إجازات السائقين
  List<DriverLeave> leavesOf(String driverId);
  Future<void> addLeave(DriverLeave leave);
  Future<void> deleteLeave(String id);
}

abstract class VehicleRepository extends ChangeNotifier {
  List<Vehicle> get items;
  Vehicle? byId(String id);
  Future<void> add(Vehicle vehicle);
  Future<void> update(Vehicle vehicle);
  Future<void> delete(String id);
}

abstract class WaybillRepository extends ChangeNotifier {
  List<Waybill> get items;
  Waybill? byId(String id);
  List<Waybill> forClient(String clientId);
  List<Waybill> forDriver(String driverId);
  List<Waybill> forVehicle(String vehicleId);
  int nextNumber(int startingNumber);
  Future<void> add(Waybill waybill);
  Future<void> update(Waybill waybill);
  Future<void> delete(String id);
}

abstract class ClaimRepository extends ChangeNotifier {
  List<Claim> get items;
  List<Payment> get payments;
  Claim? byId(String id);
  List<Claim> forClient(String clientId);
  int get nextClaimNumber;
  Future<void> add(Claim claim);
  Future<void> update(Claim claim);
  Future<void> delete(String id);
  Future<void> addPayment(Payment payment);
}

abstract class FinanceRepository extends ChangeNotifier {
  List<CashBox> get cashBoxes;
  List<FinanceTxn> get transactions;
  CashBox? cashBoxById(String id);

  /// رصيد الخزينة الحالي (الافتتاحي + الداخل − الخارج)
  double balanceOf(String cashBoxId);

  /// إجمالي أرصدة كل الخزائن
  double get totalBalance;

  /// حركات خزينة معينة
  List<FinanceTxn> txnsOf(String cashBoxId);

  /// رصيد عهدة سائق (المُسلَّم − المُستلَم)
  double driverCustody(String driverId);

  /// كل السائقين اللي عليهم عهدة مفتوحة
  Map<String, double> get openCustodies;

  /// إجمالي المدفوع لمالك مركبة (نقل بالغير) — حركات ownerPayment باسمه
  double paidToOwner(String ownerName);

  Future<void> addCashBox(CashBox box);
  Future<void> addTxn(FinanceTxn txn);
  Future<void> deleteTxn(String id);

  // ===== الشيكات =====
  List<Check> get checks;
  Future<void> addCheck(Check check);
  Future<void> updateCheck(Check check);
  Future<void> deleteCheck(String id);
}
