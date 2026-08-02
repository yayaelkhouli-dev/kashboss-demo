/// نماذج البيانات لبرنامج بوليصة الشحن
library;

// ============ التعدادات (Enums) ============

/// نوع ملكية المركبة
enum VehicleOwnership { owned, subcontracted }

extension VehicleOwnershipX on VehicleOwnership {
  String get label => switch (this) {
    VehicleOwnership.owned => 'ملك الشركة',
    VehicleOwnership.subcontracted => 'نقل بالغير',
  };
}

/// طريقة الدفع
enum PaymentMethod { cash, bankTransfer, check, instapay, fawry, vodafoneCash }

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
    PaymentMethod.cash => 'نقدي',
    PaymentMethod.bankTransfer => 'تحويل بنكي',
    PaymentMethod.check => 'شيك',
    PaymentMethod.instapay => 'إنستاباي',
    PaymentMethod.fawry => 'فوري',
    PaymentMethod.vodafoneCash => 'فودافون كاش',
  };
}

/// حالة البوليصة
enum WaybillStatus { issued, delivered, cancelled }

extension WaybillStatusX on WaybillStatus {
  String get label => switch (this) {
    WaybillStatus.issued => 'صادرة',
    WaybillStatus.delivered => 'تم التسليم',
    WaybillStatus.cancelled => 'ملغاة',
  };
}

/// حالة المطالبة المالية
enum ClaimStatus { open, sent, partiallyPaid, paid }

extension ClaimStatusX on ClaimStatus {
  String get label => switch (this) {
    ClaimStatus.open => 'مفتوحة',
    ClaimStatus.sent => 'مُرسلة',
    ClaimStatus.partiallyPaid => 'سداد جزئي',
    ClaimStatus.paid => 'مسددة',
  };
}

// ============ بيانات الشركة ============

class Company {
  final String name;
  final String activityLine;
  final List<String> phones;
  final String address;
  final String commercialRegNo; // السجل التجاري
  final String taxCardNo; // البطاقة الضريبية
  final String? logoPath;
  final String termsText; // نص الشروط أسفل البوليصة
  final String waybillTemplate; // classic
  final int startingWaybillNumber;

  const Company({
    required this.name,
    this.activityLine = '',
    this.phones = const [],
    this.address = '',
    this.commercialRegNo = '',
    this.taxCardNo = '',
    this.logoPath,
    this.termsText = '',
    this.waybillTemplate = 'classic',
    this.startingWaybillNumber = 1,
  });

  Company copyWith({
    String? name,
    String? activityLine,
    List<String>? phones,
    String? address,
    String? commercialRegNo,
    String? taxCardNo,
    String? logoPath,
    bool clearLogo = false,
    String? termsText,
    String? waybillTemplate,
    int? startingWaybillNumber,
  }) {
    return Company(
      name: name ?? this.name,
      activityLine: activityLine ?? this.activityLine,
      phones: phones ?? this.phones,
      address: address ?? this.address,
      commercialRegNo: commercialRegNo ?? this.commercialRegNo,
      taxCardNo: taxCardNo ?? this.taxCardNo,
      logoPath: clearLogo ? null : (logoPath ?? this.logoPath),
      termsText: termsText ?? this.termsText,
      waybillTemplate: waybillTemplate ?? this.waybillTemplate,
      startingWaybillNumber: startingWaybillNumber ?? this.startingWaybillNumber,
    );
  }
}

// ============ العميل (شركة) ============

class Client {
  final String id;
  final String name;
  final String phone;
  final String address;
  final double defaultPrice; // سعر افتراضي مقترح
  final int paymentCycleDays; // دورة المطالبة بالأيام
  final String notes;

  const Client({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.defaultPrice = 0,
    this.paymentCycleDays = 15,
    this.notes = '',
  });

  Client copyWith({
    String? name,
    String? phone,
    String? address,
    double? defaultPrice,
    int? paymentCycleDays,
    String? notes,
  }) {
    return Client(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      defaultPrice: defaultPrice ?? this.defaultPrice,
      paymentCycleDays: paymentCycleDays ?? this.paymentCycleDays,
      notes: notes ?? this.notes,
    );
  }
}

// ============ السائق ============

class Driver {
  final String id;
  final String name;
  final String phone;
  final String licenseNumber;
  final double salary; // الراتب الشهري
  final String notes;

  const Driver({
    required this.id,
    required this.name,
    this.phone = '',
    this.licenseNumber = '',
    this.salary = 0,
    this.notes = '',
  });

  Driver copyWith({
    String? name,
    String? phone,
    String? licenseNumber,
    double? salary,
    String? notes,
  }) {
    return Driver(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      salary: salary ?? this.salary,
      notes: notes ?? this.notes,
    );
  }
}

// ============ إجازة السائق ============

class DriverLeave {
  final String id;
  final String driverId;
  final DateTime fromDate;
  final DateTime toDate;
  final String reason;

  const DriverLeave({
    required this.id,
    required this.driverId,
    required this.fromDate,
    required this.toDate,
    this.reason = '',
  });

  /// عدد أيام الإجازة (شامل الطرفين)
  int get days => toDate.difference(fromDate).inDays + 1;
}

// ============ المركبة ============

class Vehicle {
  final String id;
  final String plateNumber; // رقم اللوحة
  final String trailerNumber; // رقم المقطورة
  final String vehicleType; // نوع المركبة (تريلا / نص نقل / مقطورة...)
  final VehicleOwnership ownership;
  final String ownerName; // اسم المالك لو بالغير
  final double defaultCost; // تكلفة افتراضية (تُدفع لمالك المركبة) — داخلية
  final String notes;

  const Vehicle({
    required this.id,
    required this.plateNumber,
    this.trailerNumber = '',
    this.vehicleType = '',
    this.ownership = VehicleOwnership.owned,
    this.ownerName = '',
    this.defaultCost = 0,
    this.notes = '',
  });

  Vehicle copyWith({
    String? plateNumber,
    String? trailerNumber,
    String? vehicleType,
    VehicleOwnership? ownership,
    String? ownerName,
    double? defaultCost,
    String? notes,
  }) {
    return Vehicle(
      id: id,
      plateNumber: plateNumber ?? this.plateNumber,
      trailerNumber: trailerNumber ?? this.trailerNumber,
      vehicleType: vehicleType ?? this.vehicleType,
      ownership: ownership ?? this.ownership,
      ownerName: ownerName ?? this.ownerName,
      defaultCost: defaultCost ?? this.defaultCost,
      notes: notes ?? this.notes,
    );
  }
}

// ============ البوليصة ============

class Waybill {
  final String id;
  final int number;
  final DateTime date;
  final String clientId;
  final String? driverId;
  final String? vehicleId;
  final String fromLocation;
  final String toLocation;
  final String receiverName;
  final String permitNumber; // رقم الإذن (من العميل)
  final String vehicleType; // نوع المركبة (منقول من المركبة وقت الإنشاء)
  final String cargoType;
  final String quantity; // نص حر: "24 طبلية"
  final String weight; // نص حر: "22 طن"
  final double freightPrice; // النولون / السعر
  final double advance; // المقدَّم
  final double vehicleCost; // تكلفة المركبة — داخلية لا تُطبع
  final double tollFee; // الكارتة — مصروف داخلي لا يُطبع
  final double driverTip; // إكرامية السائق — مصروف داخلي لا يُطبع
  final String notes;
  final WaybillStatus status;

  const Waybill({
    required this.id,
    required this.number,
    required this.date,
    required this.clientId,
    this.driverId,
    this.vehicleId,
    this.permitNumber = '',
    this.vehicleType = '',
    this.fromLocation = '',
    this.toLocation = '',
    this.receiverName = '',
    this.cargoType = '',
    this.quantity = '',
    this.weight = '',
    this.freightPrice = 0,
    this.advance = 0,
    this.vehicleCost = 0,
    this.tollFee = 0,
    this.driverTip = 0,
    this.notes = '',
    this.status = WaybillStatus.issued,
  });

  double get remaining => freightPrice - advance; // الباقي
  // ربح النقلة — داخلي: السعر ناقص (تكلفة العربية + الكارتة + الإكرامية)
  double get profit => freightPrice - vehicleCost - tollFee - driverTip;

  Waybill copyWith({
    int? number,
    DateTime? date,
    String? clientId,
    String? driverId,
    String? vehicleId,
    String? permitNumber,
    String? vehicleType,
    String? fromLocation,
    String? toLocation,
    String? receiverName,
    String? cargoType,
    String? quantity,
    String? weight,
    double? freightPrice,
    double? advance,
    double? vehicleCost,
    double? tollFee,
    double? driverTip,
    String? notes,
    WaybillStatus? status,
  }) {
    return Waybill(
      id: id,
      number: number ?? this.number,
      date: date ?? this.date,
      clientId: clientId ?? this.clientId,
      driverId: driverId ?? this.driverId,
      vehicleId: vehicleId ?? this.vehicleId,
      permitNumber: permitNumber ?? this.permitNumber,
      vehicleType: vehicleType ?? this.vehicleType,
      fromLocation: fromLocation ?? this.fromLocation,
      toLocation: toLocation ?? this.toLocation,
      receiverName: receiverName ?? this.receiverName,
      cargoType: cargoType ?? this.cargoType,
      quantity: quantity ?? this.quantity,
      weight: weight ?? this.weight,
      freightPrice: freightPrice ?? this.freightPrice,
      advance: advance ?? this.advance,
      vehicleCost: vehicleCost ?? this.vehicleCost,
      tollFee: tollFee ?? this.tollFee,
      driverTip: driverTip ?? this.driverTip,
      notes: notes ?? this.notes,
      status: status ?? this.status,
    );
  }
}

// ============ المطالبة المالية ============

class Claim {
  final String id;
  final int number;
  final String clientId;
  final DateTime periodFrom;
  final DateTime periodTo;
  final List<String> waybillIds;
  final double subtotal; // إجمالي بوليصة الفترة (الباقي)
  final double previousBalance; // رصيد مرحّل من مطالبة سابقة
  final double discount; // خصم
  final double amountPaid; // المسدد
  final ClaimStatus status;
  final String notes; // ملاحظات المطالبة
  final DateTime createdAt;

  const Claim({
    required this.id,
    required this.number,
    required this.clientId,
    required this.periodFrom,
    required this.periodTo,
    this.waybillIds = const [],
    this.subtotal = 0,
    this.previousBalance = 0,
    this.discount = 0,
    this.amountPaid = 0,
    this.status = ClaimStatus.open,
    this.notes = '',
    required this.createdAt,
  });

  double get total => subtotal + previousBalance - discount; // المطلوب سداده
  double get outstanding => total - amountPaid; // المتبقي

  Claim copyWith({
    double? discount,
    double? amountPaid,
    ClaimStatus? status,
  }) {
    return Claim(
      id: id,
      number: number,
      clientId: clientId,
      periodFrom: periodFrom,
      periodTo: periodTo,
      waybillIds: waybillIds,
      subtotal: subtotal,
      previousBalance: previousBalance,
      discount: discount ?? this.discount,
      amountPaid: amountPaid ?? this.amountPaid,
      status: status ?? this.status,
      notes: notes,
      createdAt: createdAt,
    );
  }
}

// ============ الدفعة / التحصيل ============

class Payment {
  final String id;
  final String clientId;
  final String? claimId;
  final DateTime date;
  final double amount;
  final PaymentMethod method;
  final DateTime? checkDueDate; // تاريخ استحقاق الشيك
  final String checkNumber;
  final String notes;

  const Payment({
    required this.id,
    required this.clientId,
    this.claimId,
    required this.date,
    required this.amount,
    this.method = PaymentMethod.cash,
    this.checkDueDate,
    this.checkNumber = '',
    this.notes = '',
  });
}

// ============ المالية: الخزائن والحركات ============

/// نوع حركة الخزينة
enum CashTxnType {
  income, // تحصيل / إيراد (داخل)
  capital, // إيداع رأس مال (داخل)
  expense, // مصروف (خارج)
  ownerPayment, // دفعة لمالك مركبة (نقل بالغير) — خارج
  advance, // سلفة للسائق (تُخصم من الراتب لاحقًا) — خارج
  custodyGiven, // تسليم عهدة (خارج لسائق/موظف)
  custodyReturned, // استلام عهدة (داخل من سائق/موظف)
  transfer, // تحويل بين خزينتين
}

extension CashTxnTypeX on CashTxnType {
  String get label => switch (this) {
    CashTxnType.income => 'تحصيل',
    CashTxnType.capital => 'رأس مال',
    CashTxnType.expense => 'مصروف',
    CashTxnType.ownerPayment => 'دفعة لمالك مركبة',
    CashTxnType.advance => 'سلفة',
    CashTxnType.custodyGiven => 'تسليم عهدة',
    CashTxnType.custodyReturned => 'استلام عهدة',
    CashTxnType.transfer => 'تحويل',
  };

  /// هل الحركة داخلة على الخزينة الأساسية؟ (لأغراض الحساب)
  bool get isInflow =>
      this == CashTxnType.income ||
      this == CashTxnType.capital ||
      this == CashTxnType.custodyReturned;
}

/// بند المصروف
enum ExpenseCategory { fuel, maintenance, toll, tip, salary, rent, office, other }

extension ExpenseCategoryX on ExpenseCategory {
  String get label => switch (this) {
    ExpenseCategory.fuel => 'وقود / سولار',
    ExpenseCategory.maintenance => 'صيانة وإصلاح',
    ExpenseCategory.toll => 'كارتة ورسوم طرق',
    ExpenseCategory.tip => 'إكراميات',
    ExpenseCategory.salary => 'رواتب وأجور',
    ExpenseCategory.rent => 'إيجار',
    ExpenseCategory.office => 'مصاريف مكتب',
    ExpenseCategory.other => 'أخرى',
  };
}

/// خزينة (نقدية أو بنك)
class CashBox {
  final String id;
  final String name;
  final bool isBank;
  final double openingBalance;

  const CashBox({
    required this.id,
    required this.name,
    this.isBank = false,
    this.openingBalance = 0,
  });

  CashBox copyWith({String? name, bool? isBank, double? openingBalance}) {
    return CashBox(
      id: id,
      name: name ?? this.name,
      isBank: isBank ?? this.isBank,
      openingBalance: openingBalance ?? this.openingBalance,
    );
  }
}

/// حركة مالية على خزينة
class FinanceTxn {
  final String id;
  final DateTime date;
  final CashTxnType type;
  final double amount;
  final String cashBoxId; // الخزينة (المصدر في حالة التحويل)
  final String? toCashBoxId; // الخزينة الوجهة (للتحويل فقط)
  final ExpenseCategory? category; // بند المصروف (للمصروفات)
  final String? driverId; // السائق (للعُهد أو مصروف مرتبط بسائق)
  final String? vehicleId; // المركبة (لمصروف مرتبط بمركبة)
  final String? waybillId; // البوليصة / النقلة (لمصروف مرتبط بنقلة معيّنة)
  final String partyName; // اسم طرف حر (مثلاً مالك مركبة)
  final String description;

  const FinanceTxn({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.cashBoxId,
    this.toCashBoxId,
    this.category,
    this.driverId,
    this.vehicleId,
    this.waybillId,
    this.partyName = '',
    this.description = '',
  });
}

// ============ الشيكات ============

/// اتجاه الشيك: وارد (لنا من عميل) أو صادر (منّا لمورّد/مالك مركبة)
enum CheckDirection { incoming, outgoing }

extension CheckDirectionX on CheckDirection {
  String get label => switch (this) {
    CheckDirection.incoming => 'وارد',
    CheckDirection.outgoing => 'صادر',
  };
}

/// حالة الشيك
enum CheckStatus { pending, cleared, bounced }

extension CheckStatusX on CheckStatus {
  String get label => switch (this) {
    CheckStatus.pending => 'قيد الاستحقاق',
    CheckStatus.cleared => 'تم التحصيل / الصرف',
    CheckStatus.bounced => 'مرتجع',
  };
}

/// شيك وارد أو صادر بتاريخ استحقاق
class Check {
  final String id;
  final CheckDirection direction;
  final String number; // رقم الشيك
  final String bankName; // اسم البنك
  final String partyName; // الساحب (للوارد) أو المستفيد (للصادر)
  final double amount;
  final DateTime issueDate; // تاريخ التحرير
  final DateTime dueDate; // تاريخ الاستحقاق
  final String cashBoxId; // الخزينة/البنك المرتبط عند التحصيل أو الصرف
  final CheckStatus status;
  final String notes;

  const Check({
    required this.id,
    required this.direction,
    required this.number,
    this.bankName = '',
    this.partyName = '',
    required this.amount,
    required this.issueDate,
    required this.dueDate,
    required this.cashBoxId,
    this.status = CheckStatus.pending,
    this.notes = '',
  });

  Check copyWith({CheckStatus? status, String? cashBoxId}) {
    return Check(
      id: id,
      direction: direction,
      number: number,
      bankName: bankName,
      partyName: partyName,
      amount: amount,
      issueDate: issueDate,
      dueDate: dueDate,
      cashBoxId: cashBoxId ?? this.cashBoxId,
      status: status ?? this.status,
      notes: notes,
    );
  }
}
