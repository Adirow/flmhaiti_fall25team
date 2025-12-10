enum PrescriptionStatus {
  pending,
  partiallyFilled,
  completed,
  cancelled,
  expired,
}

class Prescription {
  final String id;
  final String patientId;
  final String? patientName; // For display purposes
  final String prescriberId;
  final String? prescriberName; // For display purposes
  final String medicationId;
  final String? medicationName; // For display purposes
  final double? dosage;
  final String? frequency;
  final String? duration;
  final double? quantityPrescribed;
  final String? diagnosisIndication;
  final DateTime? dateExpires;
  final String? specialInstructions;
  final double? quantityDispensed;
  final PrescriptionStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Prescription({
    required this.id,
    required this.patientId,
    this.patientName,
    required this.prescriberId,
    this.prescriberName,
    required this.medicationId,
    this.medicationName,
    this.dosage,
    this.frequency,
    this.duration,
    this.quantityPrescribed,
    this.diagnosisIndication,
    this.dateExpires,
    this.specialInstructions,
    this.quantityDispensed,
    required this.status,
    required this.createdAt,
    this.updatedAt,
  });

  factory Prescription.fromJson(Map<String, dynamic> json) {
    // Handle status enum conversion
    String statusStr = json['status'] as String;
    PrescriptionStatus status;
    switch (statusStr) {
      case 'pending':
        status = PrescriptionStatus.pending;
        break;
      case 'partially_filled':
        status = PrescriptionStatus.partiallyFilled;
        break;
      case 'completed':
        status = PrescriptionStatus.completed;
        break;
      case 'cancelled':
        status = PrescriptionStatus.cancelled;
        break;
      case 'expired':
        status = PrescriptionStatus.expired;
        break;
      default:
        status = PrescriptionStatus.pending;
    }

    return Prescription(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      patientName: json['patient_name'] as String?,
      prescriberId: json['prescriber_id'] as String,
      prescriberName: json['prescriber_name'] as String?,
      medicationId: json['medication_id'] as String,
      medicationName: json['medication_name'] as String?,
      dosage: json['dosage'] != null ? (json['dosage'] as num).toDouble() : null,
      frequency: json['frequency'] as String?,
      duration: json['duration'] as String?,
      quantityPrescribed: json['quantity_prescribed'] != null
          ? (json['quantity_prescribed'] as num).toDouble()
          : null,
      diagnosisIndication: json['diagnosis_indication'] as String?,
      dateExpires: json['date_expires'] != null
          ? DateTime.parse(json['date_expires'] as String)
          : null,
      specialInstructions: json['special_instructions'] as String?,
      quantityDispensed: json['quantity_dispensed'] != null
          ? (json['quantity_dispensed'] as num).toDouble()
          : null,
      status: status,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    String statusStr;
    switch (status) {
      case PrescriptionStatus.pending:
        statusStr = 'pending';
        break;
      case PrescriptionStatus.partiallyFilled:
        statusStr = 'partially_filled';
        break;
      case PrescriptionStatus.completed:
        statusStr = 'completed';
        break;
      case PrescriptionStatus.cancelled:
        statusStr = 'cancelled';
        break;
      case PrescriptionStatus.expired:
        statusStr = 'expired';
        break;
    }

    return {
      'id': id,
      'patient_id': patientId,
      'patient_name': patientName,
      'prescriber_id': prescriberId,
      'prescriber_name': prescriberName,
      'medication_id': medicationId,
      'medication_name': medicationName,
      'dosage': dosage,
      'frequency': frequency,
      'duration': duration,
      'quantity_prescribed': quantityPrescribed,
      'diagnosis_indication': diagnosisIndication,
      'date_expires': dateExpires?.toIso8601String(),
      'special_instructions': specialInstructions,
      'quantity_dispensed': quantityDispensed,
      'status': statusStr,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  Prescription copyWith({
    String? id,
    String? patientId,
    String? patientName,
    String? prescriberId,
    String? prescriberName,
    String? medicationId,
    String? medicationName,
    double? dosage,
    String? frequency,
    String? duration,
    double? quantityPrescribed,
    String? diagnosisIndication,
    DateTime? dateExpires,
    String? specialInstructions,
    double? quantityDispensed,
    PrescriptionStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      Prescription(
        id: id ?? this.id,
        patientId: patientId ?? this.patientId,
        patientName: patientName ?? this.patientName,
        prescriberId: prescriberId ?? this.prescriberId,
        prescriberName: prescriberName ?? this.prescriberName,
        medicationId: medicationId ?? this.medicationId,
        medicationName: medicationName ?? this.medicationName,
        dosage: dosage ?? this.dosage,
        frequency: frequency ?? this.frequency,
        duration: duration ?? this.duration,
        quantityPrescribed: quantityPrescribed ?? this.quantityPrescribed,
        diagnosisIndication: diagnosisIndication ?? this.diagnosisIndication,
        dateExpires: dateExpires ?? this.dateExpires,
        specialInstructions: specialInstructions ?? this.specialInstructions,
        quantityDispensed: quantityDispensed ?? this.quantityDispensed,
        status: status ?? this.status,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}