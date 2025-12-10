class Medication {
  final String id;
  final String? genericName;
  final String? brandName;
  final String? form;
  final String? strength;
  final String? route;
  final String? dispensingUnit;
  final String? therapeuticClass;
  final bool? requiresRefrig; // Note: DB column is requires_refrigeration
  final String? manufacturer;
  final bool? active;
  final String? notes;
  final int totalInventoryQuantity; // Sum of quantity_on_hand from inventory_item
  final int? minQuantity; // Minimum quantity threshold for reorder alerts
  final DateTime createdAt;

  Medication({
    required this.id,
    this.genericName,
    this.brandName,
    this.form,
    this.strength,
    this.route,
    this.dispensingUnit,
    this.therapeuticClass,
    this.requiresRefrig,
    this.manufacturer,
    this.active,
    this.notes,
    this.totalInventoryQuantity = 0,
    this.minQuantity,
    required this.createdAt,
  });

  factory Medication.fromJson(Map<String, dynamic> json) => Medication(
        id: json['id'] as String,
        genericName: json['generic_name'] as String?,
        brandName: json['brand_name'] as String?,
        form: json['form'] as String?,
        strength: json['strength'] as String?,
        route: json['route'] as String?,
        dispensingUnit: json['dispensing_unit'] as String?,
        therapeuticClass: json['therapeutic_class'] as String?,
        requiresRefrig: json['requires_refrigeration'] as bool?,
        manufacturer: json['manufacturer'] as String?,
        active: json['active'] as bool?,
        notes: json['notes'] as String?,
        totalInventoryQuantity: json['total_inventory_quantity'] != null
            ? (json['total_inventory_quantity'] as num).toInt()
            : 0,
        minQuantity: json['min_quantity'] != null
            ? (json['min_quantity'] as num).toInt()
            : null,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'generic_name': genericName,
        'brand_name': brandName,
        'form': form,
        'strength': strength,
        'route': route,
        'dispensing_unit': dispensingUnit,
        'therapeutic_class': therapeuticClass,
        'requires_refrigeration': requiresRefrig,
        'manufacturer': manufacturer,
        'active': active,
        'notes': notes,
        'total_inventory_quantity': totalInventoryQuantity,
        'min_quantity': minQuantity,
        'created_at': createdAt.toIso8601String(),
      };

  Medication copyWith({
    String? id,
    String? genericName,
    String? brandName,
    String? form,
    String? strength,
    String? route,
    String? dispensingUnit,
    String? therapeuticClass,
    bool? requiresRefrig,
    String? manufacturer,
    bool? active,
    String? notes,
    int? totalInventoryQuantity,
    int? minQuantity,
    DateTime? createdAt,
  }) =>
      Medication(
        id: id ?? this.id,
        genericName: genericName ?? this.genericName,
        brandName: brandName ?? this.brandName,
        form: form ?? this.form,
        strength: strength ?? this.strength,
        route: route ?? this.route,
        dispensingUnit: dispensingUnit ?? this.dispensingUnit,
        therapeuticClass: therapeuticClass ?? this.therapeuticClass,
        requiresRefrig: requiresRefrig ?? this.requiresRefrig,
        manufacturer: manufacturer ?? this.manufacturer,
        active: active ?? this.active,
        notes: notes ?? this.notes,
        totalInventoryQuantity: totalInventoryQuantity ?? this.totalInventoryQuantity,
        minQuantity: minQuantity ?? this.minQuantity,
        createdAt: createdAt ?? this.createdAt,
      );

  // Helper to check if medication is low on stock
  bool get isLowStock {
    if (minQuantity == null) return false;
    return totalInventoryQuantity <= minQuantity!;
  }
}
