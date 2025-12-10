class MedicationDispense {
  final String id;
  final String inventoryItemId;
  final String? inventoryItemBatchLot; // For display
  final String patientId;
  final String? patientName; // For display
  final String medicationId;
  final String? medicationName; // For display
  final String dispensedBy;
  final String? dispensedByName; // For display
  final double quantityDispensed;
  final DateTime dateTimeDispensed;
  final double? copayAmount;
  final String? instructionsGiven;
  final DateTime createdAt;

  MedicationDispense({
    required this.id,
    required this.inventoryItemId,
    this.inventoryItemBatchLot,
    required this.patientId,
    this.patientName,
    required this.medicationId,
    this.medicationName,
    required this.dispensedBy,
    this.dispensedByName,
    required this.quantityDispensed,
    required this.dateTimeDispensed,
    this.copayAmount,
    this.instructionsGiven,
    required this.createdAt,
  });

  factory MedicationDispense.fromJson(Map<String, dynamic> json) {
    return MedicationDispense(
      id: json['id'] as String,
      inventoryItemId: json['inventory_item_id'] as String,
      inventoryItemBatchLot: json['inventory_item_batch_lot'] as String?,
      patientId: json['patient_id'] as String,
      patientName: json['patient_name'] as String?,
      medicationId: json['medication_id'] as String,
      medicationName: json['medication_name'] as String?,
      dispensedBy: json['dispensed_by'] as String,
      dispensedByName: json['dispensed_by_name'] as String?,
      quantityDispensed: (json['quantity_dispensed'] as num).toDouble(),
      dateTimeDispensed: DateTime.parse(json['date_time_dispensed'] as String),
      copayAmount: json['copay_amount'] != null
          ? (json['copay_amount'] as num).toDouble()
          : null,
      instructionsGiven: json['instructions_given'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'inventory_item_id': inventoryItemId,
        'patient_id': patientId,
        'medication_id': medicationId,
        'dispensed_by': dispensedBy,
        'quantity_dispensed': quantityDispensed,
        'date_time_dispensed': dateTimeDispensed.toIso8601String(),
        'copay_amount': copayAmount,
        'instructions_given': instructionsGiven,
        'created_at': createdAt.toIso8601String(),
      };
}

