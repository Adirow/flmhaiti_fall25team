enum InventoryStatus {
  available,
  expired,
  quarantined,
  recalled,
  damaged,
  reserved,
}

class InventoryItem {
  final String id;
  final String medicationId;
  final String? medicationName; // For display purposes
  final String? medicationBrandName; // For display purposes
  final String? batchLotNumber;
  final DateTime? expirationDate;
  final int quantityOnHand;
  final double? unitCost;
  final DateTime? dateReceived;
  final String? storageLocation;
  final int? reorderPoint;
  final InventoryStatus status;
  final DateTime createdAt;

  InventoryItem({
    required this.id,
    required this.medicationId,
    this.medicationName,
    this.medicationBrandName,
    this.batchLotNumber,
    this.expirationDate,
    required this.quantityOnHand,
    this.unitCost,
    this.dateReceived,
    this.storageLocation,
    this.reorderPoint,
    required this.status,
    required this.createdAt,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    // Handle status enum conversion
    String statusStr = json['status'] as String;
    InventoryStatus status;
    switch (statusStr) {
      case 'available':
        status = InventoryStatus.available;
        break;
      case 'expired':
        status = InventoryStatus.expired;
        break;
      case 'quarantined':
        status = InventoryStatus.quarantined;
        break;
      case 'recalled':
        status = InventoryStatus.recalled;
        break;
      case 'damaged':
        status = InventoryStatus.damaged;
        break;
      case 'reserved':
        status = InventoryStatus.reserved;
        break;
      default:
        status = InventoryStatus.available;
    }

    return InventoryItem(
      id: json['id'] as String,
      medicationId: json['medication_id'] as String,
      medicationName: json['medication_name'] as String?,
      medicationBrandName: json['medication_brand_name'] as String?,
      batchLotNumber: json['batch_lot_number'] as String?,
      expirationDate: json['expiration_date'] != null
          ? DateTime.parse(json['expiration_date'] as String)
          : null,
      quantityOnHand: json['quantity_on_hand'] as int,
      unitCost: json['unit_cost'] != null
          ? (json['unit_cost'] as num).toDouble()
          : null,
      dateReceived: json['date_received'] != null
          ? DateTime.parse(json['date_received'] as String)
          : null,
      storageLocation: json['storage_location'] as String?,
      reorderPoint: json['reorder_point'] as int?,
      status: status,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    String statusStr;
    switch (status) {
      case InventoryStatus.available:
        statusStr = 'available';
        break;
      case InventoryStatus.expired:
        statusStr = 'expired';
        break;
      case InventoryStatus.quarantined:
        statusStr = 'quarantined';
        break;
      case InventoryStatus.recalled:
        statusStr = 'recalled';
        break;
      case InventoryStatus.damaged:
        statusStr = 'damaged';
        break;
      case InventoryStatus.reserved:
        statusStr = 'reserved';
        break;
    }

    return {
      'id': id,
      'medication_id': medicationId,
      'batch_lot_number': batchLotNumber,
      'expiration_date':
          expirationDate?.toIso8601String().split('T')[0], // Date only
      'quantity_on_hand': quantityOnHand,
      'unit_cost': unitCost,
      'date_received':
          dateReceived?.toIso8601String().split('T')[0], // Date only
      'storage_location': storageLocation,
      'reorder_point': reorderPoint,
      'status': statusStr,
      'created_at': createdAt.toIso8601String(),
    };
  }

  InventoryItem copyWith({
    String? id,
    String? medicationId,
    String? medicationName,
    String? medicationBrandName,
    String? batchLotNumber,
    DateTime? expirationDate,
    int? quantityOnHand,
    double? unitCost,
    DateTime? dateReceived,
    String? storageLocation,
    int? reorderPoint,
    InventoryStatus? status,
    DateTime? createdAt,
  }) =>
      InventoryItem(
        id: id ?? this.id,
        medicationId: medicationId ?? this.medicationId,
        medicationName: medicationName ?? this.medicationName,
        medicationBrandName: medicationBrandName ?? this.medicationBrandName,
        batchLotNumber: batchLotNumber ?? this.batchLotNumber,
        expirationDate: expirationDate ?? this.expirationDate,
        quantityOnHand: quantityOnHand ?? this.quantityOnHand,
        unitCost: unitCost ?? this.unitCost,
        dateReceived: dateReceived ?? this.dateReceived,
        storageLocation: storageLocation ?? this.storageLocation,
        reorderPoint: reorderPoint ?? this.reorderPoint,
        status: status ?? this.status,
        createdAt: createdAt ?? this.createdAt,
      );

  // Helper to check if item is low on stock
  bool get isLowStock {
    if (reorderPoint == null) return false;
    return quantityOnHand <= reorderPoint!;
  }

  // Helper to check if item is expired
  bool get isExpired {
    if (expirationDate == null) return false;
    return DateTime.now().isAfter(expirationDate!);
  }
}
