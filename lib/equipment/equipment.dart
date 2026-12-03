import '../core/json/json_read.dart';

enum EquipmentStatus {
  available('AVAILABLE', 'Disponible'),
  borrowed('BORROWED', 'Prestado'),
  maintenance('MAINTENANCE', 'Mantenimiento'),
  retired('RETIRED', 'Retirado');

  const EquipmentStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static EquipmentStatus fromApi(Object? raw) {
    for (final value in EquipmentStatus.values) {
      if (value.apiValue == raw) return value;
    }
    return EquipmentStatus.available;
  }
}

enum EquipmentCondition {
  good('GOOD', 'Bueno'),
  fair('FAIR', 'Regular'),
  damaged('DAMAGED', 'Dañado');

  const EquipmentCondition(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static EquipmentCondition fromApi(Object? raw) {
    for (final value in EquipmentCondition.values) {
      if (value.apiValue == raw) return value;
    }
    return EquipmentCondition.good;
  }
}

class EquipmentMinistry {
  const EquipmentMinistry({required this.id, required this.name});

  final int id;
  final String name;

  factory EquipmentMinistry.fromJson(Map<String, dynamic> json) {
    return EquipmentMinistry(
      id: readInt(json['id']),
      name: readString(json['name']) ?? 'Ministerio',
    );
  }
}

class EquipmentSummary {
  const EquipmentSummary({
    required this.id,
    required this.name,
    required this.category,
    this.brand,
    this.model,
  });

  final int id;
  final String name;
  final String category;
  final String? brand;
  final String? model;

  String get detail {
    final parts = <String>[
      category,
      ?brand,
      ?model,
    ];
    return parts.join(' · ');
  }

  factory EquipmentSummary.fromJson(Map<String, dynamic> json) {
    return EquipmentSummary(
      id: readInt(json['id']),
      name: readString(json['name']) ?? 'Equipo',
      category: readString(json['category']) ?? '',
      brand: readString(json['brand']),
      model: readString(json['model']),
    );
  }
}

class EquipmentBorrower {
  const EquipmentBorrower({
    required this.ministryMemberId,
    required this.firstName,
    required this.lastName,
  });

  final int ministryMemberId;
  final String firstName;
  final String lastName;

  String get fullName => '$firstName $lastName'.trim();

  factory EquipmentBorrower.fromJson(Map<String, dynamic> json) {
    return EquipmentBorrower(
      ministryMemberId: readInt(json['ministry_member_id']),
      firstName: readString(json['first_name']) ?? '',
      lastName: readString(json['last_name']) ?? '',
    );
  }
}

class EquipmentItem {
  const EquipmentItem({
    required this.id,
    required this.name,
    required this.category,
    required this.ministry,
    required this.status,
    required this.condition,
    this.brand,
    this.model,
    this.description,
    this.serialNumber,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.activeLoan,
  });

  final int id;
  final String name;
  final String category;
  final String? brand;
  final String? model;
  final EquipmentMinistry ministry;
  final String? description;
  final String? serialNumber;
  final EquipmentStatus status;
  final EquipmentCondition condition;
  final int createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final EquipmentLoan? activeLoan;

  String get subtitle {
    final parts = <String>[
      category,
      ?brand,
      ?model,
    ];
    return parts.join(' · ');
  }

  factory EquipmentItem.fromJson(Map<String, dynamic> json) {
    final ministry = readMap(json['ministry']);
    final loan = readMap(json['active_loan']);
    return EquipmentItem(
      id: readInt(json['id']),
      name: readString(json['name']) ?? 'Equipo',
      category: readString(json['category']) ?? '',
      brand: readString(json['brand']),
      model: readString(json['model']),
      ministry: ministry == null
          ? const EquipmentMinistry(id: 0, name: 'Ministerio')
          : EquipmentMinistry.fromJson(ministry),
      description: readString(json['description']),
      serialNumber: readString(json['serial_number']),
      status: EquipmentStatus.fromApi(json['status']),
      condition: EquipmentCondition.fromApi(json['condition']),
      createdBy: readInt(json['created_by']),
      createdAt: readDateRequired(json['created_at']),
      updatedAt: readDateRequired(json['updated_at']),
      activeLoan: loan == null ? null : EquipmentLoan.fromJson(loan),
    );
  }
}

class EquipmentLoan {
  const EquipmentLoan({
    required this.id,
    required this.equipment,
    required this.ministry,
    required this.borrowedAt,
    this.expectedReturnAt,
    this.returnedAt,
    required this.conditionAtLoan,
    this.conditionAtReturn,
    required this.overdue,
    this.borrower,
    this.notes,
    this.returnNotes,
  });

  final int id;
  final EquipmentSummary equipment;
  final EquipmentMinistry ministry;
  final DateTime borrowedAt;
  final DateTime? expectedReturnAt;
  final DateTime? returnedAt;
  final EquipmentCondition conditionAtLoan;
  final EquipmentCondition? conditionAtReturn;
  final bool overdue;
  final EquipmentBorrower? borrower;
  final String? notes;
  final String? returnNotes;

  bool get isOpen => returnedAt == null;

  factory EquipmentLoan.fromJson(Map<String, dynamic> json) {
    final equipment = readMap(json['equipment']);
    final ministry = readMap(json['ministry']);
    final borrower = readMap(json['borrower']);
    return EquipmentLoan(
      id: readInt(json['id']),
      equipment: equipment == null
          ? const EquipmentSummary(id: 0, name: 'Equipo', category: '')
          : EquipmentSummary.fromJson(equipment),
      ministry: ministry == null
          ? const EquipmentMinistry(id: 0, name: 'Ministerio')
          : EquipmentMinistry.fromJson(ministry),
      borrowedAt: readDateRequired(json['borrowed_at']),
      expectedReturnAt: readDate(json['expected_return_at']),
      returnedAt: readDate(json['returned_at']),
      conditionAtLoan: EquipmentCondition.fromApi(json['condition_at_loan']),
      conditionAtReturn: json['condition_at_return'] == null
          ? null
          : EquipmentCondition.fromApi(json['condition_at_return']),
      overdue: readBool(json['overdue']),
      borrower: borrower == null ? null : EquipmentBorrower.fromJson(borrower),
      notes: readString(json['notes']),
      returnNotes: readString(json['return_notes']),
    );
  }
}

class PersonalLoan {
  const PersonalLoan({
    required this.id,
    required this.equipment,
    required this.ministry,
    required this.borrowedAt,
    this.expectedReturnAt,
    this.returnedAt,
    required this.conditionAtLoan,
    this.conditionAtReturn,
    required this.overdue,
  });

  final int id;
  final EquipmentSummary equipment;
  final EquipmentMinistry ministry;
  final DateTime borrowedAt;
  final DateTime? expectedReturnAt;
  final DateTime? returnedAt;
  final EquipmentCondition conditionAtLoan;
  final EquipmentCondition? conditionAtReturn;
  final bool overdue;

  bool get isOpen => returnedAt == null;

  factory PersonalLoan.fromJson(Map<String, dynamic> json) {
    final equipment = readMap(json['equipment']);
    final ministry = readMap(json['ministry']);
    return PersonalLoan(
      id: readInt(json['id']),
      equipment: equipment == null
          ? const EquipmentSummary(id: 0, name: 'Equipo', category: '')
          : EquipmentSummary.fromJson(equipment),
      ministry: ministry == null
          ? const EquipmentMinistry(id: 0, name: 'Ministerio')
          : EquipmentMinistry.fromJson(ministry),
      borrowedAt: readDateRequired(json['borrowed_at']),
      expectedReturnAt: readDate(json['expected_return_at']),
      returnedAt: readDate(json['returned_at']),
      conditionAtLoan: EquipmentCondition.fromApi(json['condition_at_loan']),
      conditionAtReturn: json['condition_at_return'] == null
          ? null
          : EquipmentCondition.fromApi(json['condition_at_return']),
      overdue: readBool(json['overdue']),
    );
  }
}
