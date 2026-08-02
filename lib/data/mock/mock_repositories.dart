/// النسخة الوهمية (In-Memory) من المستودعات + بيانات تجريبية للعرض.
///
/// دي اللي بتشتغل دلوقتي في مرحلة الفرونت اند. لما نوصّل Supabase
/// هنستبدلها بنسخة حقيقية بتنفّذ نفس العقود في ملف repositories.dart.
library;

import '../models.dart';
import '../repositories.dart';

int _seq = 1000;
String _id() => 'id${_seq++}';

// ============ الشركة ============

class MockCompanyRepository extends CompanyRepository {
  Company _company = const Company(
    name: 'كاشبوص للنقل والشحن',
    activityLine: 'نقل بضائع عام — جميع أنحاء الجمهورية',
    phones: ['0100 000 0000', '0111 111 1111'],
    address: 'العاشر من رمضان — المنطقة الصناعية',
    commercialRegNo: '123456',
    taxCardNo: '987-654-321',
    termsText:
        'الشركة غير مسؤولة عن العجز أو التلف الناتج عن سوء التحميل أو التغليف من طرف العميل — '
        'يُعتبر توقيع المستلم إقرارًا باستلام البضاعة كاملة وبحالة جيدة.',
    waybillTemplate: 'classic',
    startingWaybillNumber: 451,
  );

  @override
  Company get company => _company;

  @override
  Future<void> save(Company company) async {
    _company = company;
    notifyListeners();
  }
}

// ============ العملاء ============

class MockClientRepository extends ClientRepository {
  final List<Client> _items = [
    Client(
      id: _id(),
      name: 'شركة النصر للصناعات الغذائية',
      phone: '0155 555 5555',
      address: 'القاهرة',
      defaultPrice: 8500,
      paymentCycleDays: 15,
    ),
    Client(
      id: _id(),
      name: 'مصنع الدلتا للحديد',
      phone: '0128 888 8888',
      address: 'العاشر من رمضان',
      defaultPrice: 6200,
      paymentCycleDays: 30,
    ),
    Client(
      id: _id(),
      name: 'شركة الأمل للمواد الغذائية',
      phone: '0100 222 3333',
      address: 'طنطا',
      defaultPrice: 4200,
      paymentCycleDays: 7,
    ),
    Client(
      id: _id(),
      name: 'مخازن المستقبل للتوزيع',
      phone: '0106 777 9999',
      address: 'الإسكندرية',
      defaultPrice: 9000,
      paymentCycleDays: 15,
    ),
  ];

  @override
  List<Client> get items => List.unmodifiable(_items);

  @override
  Client? byId(String id) => _items.where((c) => c.id == id).firstOrNull;

  @override
  Future<void> add(Client client) async {
    _items.add(Client(
      id: _id(),
      name: client.name,
      phone: client.phone,
      address: client.address,
      defaultPrice: client.defaultPrice,
      paymentCycleDays: client.paymentCycleDays,
      notes: client.notes,
    ));
    notifyListeners();
  }

  @override
  Future<void> update(Client client) async {
    final i = _items.indexWhere((c) => c.id == client.id);
    if (i != -1) {
      _items[i] = client;
      notifyListeners();
    }
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((c) => c.id == id);
    notifyListeners();
  }
}

// ============ السائقين ============

class MockDriverRepository extends DriverRepository {
  MockDriverRepository() {
    _leaves.addAll([
      DriverLeave(
        id: _id(), driverId: _items[0].id,
        fromDate: DateTime(2026, 7, 1), toDate: DateTime(2026, 7, 3),
        reason: 'إجازة عارضة',
      ),
      DriverLeave(
        id: _id(), driverId: _items[1].id,
        fromDate: DateTime(2026, 6, 20), toDate: DateTime(2026, 6, 22),
        reason: 'ظرف عائلي',
      ),
    ]);
  }

  final List<Driver> _items = [
    Driver(id: _id(), name: 'أحمد محمد السيد', phone: '0122 222 2222', licenseNumber: 'A-45781', salary: 6000),
    Driver(id: _id(), name: 'محمود عبد الله', phone: '0111 333 4444', licenseNumber: 'B-98123', salary: 5500),
    Driver(id: _id(), name: 'سيد رجب علي', phone: '0100 555 6666', licenseNumber: 'C-11234', salary: 5000),
  ];
  final List<DriverLeave> _leaves = [];

  @override
  List<Driver> get items => List.unmodifiable(_items);

  @override
  Driver? byId(String id) => _items.where((d) => d.id == id).firstOrNull;

  @override
  Future<void> add(Driver driver) async {
    _items.add(Driver(
      id: _id(),
      name: driver.name,
      phone: driver.phone,
      licenseNumber: driver.licenseNumber,
      salary: driver.salary,
      notes: driver.notes,
    ));
    notifyListeners();
  }

  @override
  Future<void> update(Driver driver) async {
    final i = _items.indexWhere((d) => d.id == driver.id);
    if (i != -1) {
      _items[i] = driver;
      notifyListeners();
    }
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  @override
  List<DriverLeave> leavesOf(String driverId) {
    final list = _leaves.where((l) => l.driverId == driverId).toList();
    list.sort((a, b) => b.fromDate.compareTo(a.fromDate));
    return List.unmodifiable(list);
  }

  @override
  Future<void> addLeave(DriverLeave leave) async {
    _leaves.add(DriverLeave(
      id: _id(),
      driverId: leave.driverId,
      fromDate: leave.fromDate,
      toDate: leave.toDate,
      reason: leave.reason,
    ));
    notifyListeners();
  }

  @override
  Future<void> deleteLeave(String id) async {
    _leaves.removeWhere((l) => l.id == id);
    notifyListeners();
  }
}

// ============ المركبات ============

class MockVehicleRepository extends VehicleRepository {
  final List<Vehicle> _items = [
    Vehicle(id: _id(), plateNumber: 'ن ق ل 4571', trailerNumber: '892', vehicleType: 'تريلا', ownership: VehicleOwnership.owned, defaultCost: 0),
    Vehicle(id: _id(), plateNumber: 'ص ب د 2310', trailerNumber: '445', vehicleType: 'نص نقل', ownership: VehicleOwnership.owned, defaultCost: 0),
    Vehicle(id: _id(), plateNumber: 'ط ح م 7788', trailerNumber: '', vehicleType: 'مقطورة', ownership: VehicleOwnership.subcontracted, ownerName: 'شركة السريع للنقل', defaultCost: 5500),
    Vehicle(id: _id(), plateNumber: 'ر س ن 6120', trailerNumber: '301', vehicleType: 'تريلا', ownership: VehicleOwnership.subcontracted, ownerName: 'الحاج مصطفى', defaultCost: 4800),
  ];

  @override
  List<Vehicle> get items => List.unmodifiable(_items);

  @override
  Vehicle? byId(String id) => _items.where((v) => v.id == id).firstOrNull;

  @override
  Future<void> add(Vehicle vehicle) async {
    _items.add(Vehicle(
      id: _id(),
      plateNumber: vehicle.plateNumber,
      trailerNumber: vehicle.trailerNumber,
      vehicleType: vehicle.vehicleType,
      ownership: vehicle.ownership,
      ownerName: vehicle.ownerName,
      defaultCost: vehicle.defaultCost,
      notes: vehicle.notes,
    ));
    notifyListeners();
  }

  @override
  Future<void> update(Vehicle vehicle) async {
    final i = _items.indexWhere((v) => v.id == vehicle.id);
    if (i != -1) {
      _items[i] = vehicle;
      notifyListeners();
    }
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((v) => v.id == id);
    notifyListeners();
  }
}

// ============ البوليصة ============

class MockWaybillRepository extends WaybillRepository {
  MockWaybillRepository(this._clients, this._drivers, this._vehicles) {
    _seedWaybills();
  }

  final MockClientRepository _clients;
  final MockDriverRepository _drivers;
  final MockVehicleRepository _vehicles;
  final List<Waybill> _items = [];
  int _counter = 451;

  void _seedWaybills() {
    final c = _clients.items;
    final d = _drivers.items;
    final v = _vehicles.items;
    final now = DateTime(2026, 7, 17);

    _items.addAll([
      Waybill(
        id: _id(), number: _counter++, date: now.subtract(const Duration(days: 12)),
        clientId: c[0].id, driverId: d[0].id, vehicleId: v[0].id,
        permitNumber: 'إذن 1204', vehicleType: v[0].vehicleType,
        fromLocation: 'القاهرة — العاشر من رمضان', toLocation: 'الإسكندرية — برج العرب',
        receiverName: 'مخازن شركة النصر', cargoType: 'مواد غذائية معبأة',
        quantity: '24 طبلية', weight: '22 طن',
        freightPrice: 8500, advance: 3000, vehicleCost: 0, tollFee: 300, driverTip: 150,
        status: WaybillStatus.delivered,
      ),
      Waybill(
        id: _id(), number: _counter++, date: now.subtract(const Duration(days: 9)),
        clientId: c[0].id, driverId: d[1].id, vehicleId: v[2].id,
        permitNumber: 'إذن 1211', vehicleType: v[2].vehicleType,
        fromLocation: 'القاهرة', toLocation: 'أسيوط',
        receiverName: 'فرع أسيوط', cargoType: 'مواد غذائية',
        quantity: '18 طبلية', weight: '20 طن',
        freightPrice: 9500, advance: 0, vehicleCost: 5500, tollFee: 250, driverTip: 200,
        status: WaybillStatus.delivered,
      ),
      Waybill(
        id: _id(), number: _counter++, date: now.subtract(const Duration(days: 6)),
        clientId: c[2].id, driverId: d[2].id, vehicleId: v[1].id,
        permitNumber: 'إذن 553', vehicleType: v[1].vehicleType,
        fromLocation: 'العاشر من رمضان', toLocation: 'طنطا',
        receiverName: 'مخزن طنطا', cargoType: 'زيوت',
        quantity: '30 كرتونة', weight: '12 طن',
        freightPrice: 4200, advance: 1000, vehicleCost: 0, tollFee: 120, driverTip: 80,
        status: WaybillStatus.delivered,
      ),
      Waybill(
        id: _id(), number: _counter++, date: now.subtract(const Duration(days: 2)),
        clientId: c[1].id, driverId: d[0].id, vehicleId: v[3].id,
        permitNumber: 'إذن 7789', vehicleType: v[3].vehicleType,
        fromLocation: 'العاشر من رمضان', toLocation: 'السادس من أكتوبر',
        receiverName: 'مصنع أكتوبر', cargoType: 'حديد تسليح',
        quantity: '—', weight: '25 طن',
        freightPrice: 6200, advance: 2000, vehicleCost: 4800, tollFee: 180, driverTip: 100,
        status: WaybillStatus.issued,
      ),
    ]);
  }

  @override
  List<Waybill> get items {
    final list = [..._items];
    list.sort((a, b) => b.number.compareTo(a.number));
    return List.unmodifiable(list);
  }

  @override
  Waybill? byId(String id) => _items.where((w) => w.id == id).firstOrNull;

  @override
  List<Waybill> forClient(String clientId) =>
      items.where((w) => w.clientId == clientId).toList();

  @override
  List<Waybill> forDriver(String driverId) =>
      items.where((w) => w.driverId == driverId).toList();

  @override
  List<Waybill> forVehicle(String vehicleId) =>
      items.where((w) => w.vehicleId == vehicleId).toList();

  @override
  int nextNumber(int startingNumber) {
    if (_items.isEmpty) return startingNumber;
    final maxNum = _items.map((w) => w.number).reduce((a, b) => a > b ? a : b);
    return maxNum + 1;
  }

  @override
  Future<void> add(Waybill waybill) async {
    _items.add(waybill);
    notifyListeners();
  }

  @override
  Future<void> update(Waybill waybill) async {
    final i = _items.indexWhere((w) => w.id == waybill.id);
    if (i != -1) {
      _items[i] = waybill;
      notifyListeners();
    }
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((w) => w.id == id);
    notifyListeners();
  }
}

// ============ المطالبات + الدفعات ============

class MockClaimRepository extends ClaimRepository {
  final List<Claim> _items = [];
  final List<Payment> _payments = [];
  int _counter = 1;

  @override
  List<Claim> get items {
    final list = [..._items];
    list.sort((a, b) => b.number.compareTo(a.number));
    return List.unmodifiable(list);
  }

  @override
  List<Payment> get payments => List.unmodifiable(_payments);

  @override
  Claim? byId(String id) => _items.where((c) => c.id == id).firstOrNull;

  @override
  List<Claim> forClient(String clientId) =>
      items.where((c) => c.clientId == clientId).toList();

  @override
  int get nextClaimNumber => _counter;

  @override
  Future<void> add(Claim claim) async {
    _items.add(claim);
    _counter++;
    notifyListeners();
  }

  @override
  Future<void> update(Claim claim) async {
    final i = _items.indexWhere((c) => c.id == claim.id);
    if (i != -1) {
      _items[i] = claim;
      notifyListeners();
    }
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  @override
  Future<void> addPayment(Payment payment) async {
    _payments.add(payment);
    // تحديث المسدد في المطالبة المرتبطة
    if (payment.claimId != null) {
      final i = _items.indexWhere((c) => c.id == payment.claimId);
      if (i != -1) {
        final claim = _items[i];
        final newPaid = claim.amountPaid + payment.amount;
        final status = newPaid >= claim.total
            ? ClaimStatus.paid
            : (newPaid > 0 ? ClaimStatus.partiallyPaid : claim.status);
        _items[i] = claim.copyWith(amountPaid: newPaid, status: status);
      }
    }
    notifyListeners();
  }
}

// ============ المالية: الخزائن والحركات ============

class MockFinanceRepository extends FinanceRepository {
  MockFinanceRepository(this._drivers, this._waybills) {
    _seed();
  }

  final MockDriverRepository _drivers;
  final MockWaybillRepository _waybills;
  final List<CashBox> _boxes = [];
  final List<FinanceTxn> _txns = [];
  final List<Check> _checks = [];

  void _seed() {
    final main = CashBox(id: _id(), name: 'الخزينة الرئيسية', openingBalance: 50000);
    final bank = CashBox(id: _id(), name: 'بنك مصر', isBank: true, openingBalance: 120000);
    _boxes.addAll([main, bank]);

    final d = _drivers.items;
    final now = DateTime(2026, 7, 17);
    _checks.addAll([
      Check(
        id: _id(), direction: CheckDirection.incoming, number: '00451237',
        bankName: 'بنك مصر', partyName: 'شركة النصر للصناعات الغذائية',
        amount: 18500, issueDate: now.subtract(const Duration(days: 3)),
        dueDate: now.add(const Duration(days: 12)), cashBoxId: bank.id,
      ),
      Check(
        id: _id(), direction: CheckDirection.outgoing, number: '77120045',
        bankName: 'البنك الأهلي', partyName: 'شركة السريع للنقل',
        amount: 11000, issueDate: now.subtract(const Duration(days: 6)),
        dueDate: now.add(const Duration(days: 4)), cashBoxId: bank.id,
      ),
      Check(
        id: _id(), direction: CheckDirection.incoming, number: '00460912',
        bankName: 'بنك القاهرة', partyName: 'مخازن المستقبل للتوزيع',
        amount: 9000, issueDate: now.subtract(const Duration(days: 20)),
        dueDate: now.subtract(const Duration(days: 2)), cashBoxId: bank.id,
        status: CheckStatus.cleared,
      ),
    ]);
    _txns.addAll([
      FinanceTxn(
        id: _id(), date: now.subtract(const Duration(days: 5)),
        type: CashTxnType.income, amount: 15000, cashBoxId: main.id,
        description: 'تحصيل من شركة النصر',
      ),
      FinanceTxn(
        id: _id(), date: now.subtract(const Duration(days: 4)),
        type: CashTxnType.expense, amount: 3200, cashBoxId: main.id,
        category: ExpenseCategory.fuel, description: 'سولار تريلا 4571',
      ),
      FinanceTxn(
        id: _id(), date: now.subtract(const Duration(days: 3)),
        type: CashTxnType.custodyGiven, amount: 5000, cashBoxId: main.id,
        driverId: d.isNotEmpty ? d[0].id : null, description: 'عهدة رحلة أسيوط',
      ),
      FinanceTxn(
        id: _id(), date: now.subtract(const Duration(days: 2)),
        type: CashTxnType.expense, amount: 8500, cashBoxId: main.id,
        category: ExpenseCategory.maintenance, description: 'إصلاح فرامل نص نقل 2310',
      ),
      FinanceTxn(
        id: _id(), date: now.subtract(const Duration(days: 1)),
        type: CashTxnType.custodyReturned, amount: 1800, cashBoxId: main.id,
        driverId: d.isNotEmpty ? d[0].id : null, description: 'باقي عهدة أسيوط',
      ),
      FinanceTxn(
        id: _id(), date: now.subtract(const Duration(days: 2)),
        type: CashTxnType.ownerPayment, amount: 3000, cashBoxId: main.id,
        partyName: 'شركة السريع للنقل', description: 'دفعة تحت حساب نقلة أسيوط',
      ),
      // سلفة وراتب للسائق الأول (بنود شخصية)
      FinanceTxn(
        id: _id(), date: now.subtract(const Duration(days: 7)),
        type: CashTxnType.advance, amount: 2000, cashBoxId: main.id,
        driverId: d.isNotEmpty ? d[0].id : null, description: 'سلفة على الراتب',
      ),
      FinanceTxn(
        id: _id(), date: DateTime(2026, 6, 30),
        type: CashTxnType.expense, amount: 6000, cashBoxId: main.id,
        category: ExpenseCategory.salary,
        driverId: d.isNotEmpty ? d[0].id : null, description: 'راتب شهر يونيو',
      ),
    ]);

    // ربط سولار وعهدة بنقلات فعلية للسائق الأول (بنود النقلة)
    final trips = d.isNotEmpty ? _waybills.forDriver(d[0].id) : const <Waybill>[];
    if (trips.isNotEmpty) {
      final t0 = trips.first;
      _txns.addAll([
        FinanceTxn(
          id: _id(), date: t0.date, type: CashTxnType.expense, amount: 2800,
          cashBoxId: main.id, category: ExpenseCategory.fuel,
          driverId: d[0].id, vehicleId: t0.vehicleId, waybillId: t0.id,
          description: 'سولار نقلة ${t0.toLocation}',
        ),
        FinanceTxn(
          id: _id(), date: t0.date, type: CashTxnType.custodyGiven, amount: 1500,
          cashBoxId: main.id, driverId: d[0].id, waybillId: t0.id,
          description: 'عهدة نقلة ${t0.toLocation}',
        ),
      ]);
      if (trips.length > 1) {
        final t1 = trips[1];
        _txns.add(FinanceTxn(
          id: _id(), date: t1.date, type: CashTxnType.expense, amount: 3200,
          cashBoxId: main.id, category: ExpenseCategory.fuel,
          driverId: d[0].id, vehicleId: t1.vehicleId, waybillId: t1.id,
          description: 'سولار نقلة ${t1.toLocation}',
        ));
      }
    }
  }

  @override
  List<CashBox> get cashBoxes => List.unmodifiable(_boxes);

  @override
  List<FinanceTxn> get transactions {
    final list = [..._txns];
    list.sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(list);
  }

  @override
  CashBox? cashBoxById(String id) => _boxes.where((b) => b.id == id).firstOrNull;

  @override
  double balanceOf(String cashBoxId) {
    final box = cashBoxById(cashBoxId);
    var bal = box?.openingBalance ?? 0;
    for (final t in _txns) {
      if (t.type == CashTxnType.transfer) {
        if (t.cashBoxId == cashBoxId) bal -= t.amount;
        if (t.toCashBoxId == cashBoxId) bal += t.amount;
      } else if (t.cashBoxId == cashBoxId) {
        bal += t.type.isInflow ? t.amount : -t.amount;
      }
    }
    return bal;
  }

  @override
  double get totalBalance =>
      _boxes.fold<double>(0, (s, b) => s + balanceOf(b.id));

  @override
  List<FinanceTxn> txnsOf(String cashBoxId) => transactions
      .where((t) => t.cashBoxId == cashBoxId || t.toCashBoxId == cashBoxId)
      .toList();

  @override
  double driverCustody(String driverId) {
    var bal = 0.0;
    for (final t in _txns) {
      if (t.driverId != driverId) continue;
      if (t.type == CashTxnType.custodyGiven) bal += t.amount;
      if (t.type == CashTxnType.custodyReturned) bal -= t.amount;
    }
    return bal;
  }

  @override
  Map<String, double> get openCustodies {
    final map = <String, double>{};
    for (final t in _txns) {
      if (t.driverId == null) continue;
      if (t.type == CashTxnType.custodyGiven) {
        map[t.driverId!] = (map[t.driverId!] ?? 0) + t.amount;
      } else if (t.type == CashTxnType.custodyReturned) {
        map[t.driverId!] = (map[t.driverId!] ?? 0) - t.amount;
      }
    }
    map.removeWhere((_, v) => v.abs() < 0.01);
    return map;
  }

  @override
  double paidToOwner(String ownerName) {
    if (ownerName.trim().isEmpty) return 0;
    return _txns
        .where((t) => t.type == CashTxnType.ownerPayment && t.partyName == ownerName)
        .fold<double>(0, (s, t) => s + t.amount);
  }

  // ===== الشيكات =====

  @override
  List<Check> get checks {
    final list = [..._checks];
    list.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return List.unmodifiable(list);
  }

  @override
  Future<void> addCheck(Check check) async {
    _checks.add(Check(
      id: _id(),
      direction: check.direction,
      number: check.number,
      bankName: check.bankName,
      partyName: check.partyName,
      amount: check.amount,
      issueDate: check.issueDate,
      dueDate: check.dueDate,
      cashBoxId: check.cashBoxId,
      status: check.status,
      notes: check.notes,
    ));
    notifyListeners();
  }

  @override
  Future<void> updateCheck(Check check) async {
    final i = _checks.indexWhere((c) => c.id == check.id);
    if (i != -1) {
      _checks[i] = check;
      notifyListeners();
    }
  }

  @override
  Future<void> deleteCheck(String id) async {
    _checks.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  @override
  Future<void> addCashBox(CashBox box) async {
    _boxes.add(CashBox(
      id: _id(),
      name: box.name,
      isBank: box.isBank,
      openingBalance: box.openingBalance,
    ));
    notifyListeners();
  }

  @override
  Future<void> addTxn(FinanceTxn txn) async {
    _txns.add(txn);
    notifyListeners();
  }

  @override
  Future<void> deleteTxn(String id) async {
    _txns.removeWhere((t) => t.id == id);
    notifyListeners();
  }
}

// معرّف عام لإنشاء IDs جديدة من الشاشات
String newId() => _id();
