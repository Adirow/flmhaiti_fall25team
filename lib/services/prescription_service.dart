import 'package:flmhaiti_fall25team/models/prescription.dart';
import 'package:flmhaiti_fall25team/supabase/supabase_config.dart';
import 'package:flmhaiti_fall25team/supabase/supabase_utils.dart';

class PrescriptionService {
  static final PrescriptionService _instance = PrescriptionService._();
  factory PrescriptionService() => _instance;
  PrescriptionService._();

  /// Get all prescriptions
  Future<List<Prescription>> getAllPrescriptions() async {
    try {
      final data = await SupabaseConfig.client
          .from('prescription')
          .select('*')
          .order('created_at', ascending: false);

      // Load patient and medication names separately
      final prescriptions = <Prescription>[];
      for (final json in data) {
        // Load patient name
        String? patientName;
        try {
          final patientData = await SupabaseConfig.client
              .from('patients')
              .select('name')
              .eq('id', json['patient_id'] as String)
              .maybeSingle();
          patientName = patientData?['name'] as String?;
        } catch (e) {
          // Ignore if patient not found
        }
        
        // Load medication name
        String? medicationName;
        try {
          final medicationData = await SupabaseConfig.client
              .from('medication')
              .select('generic_name, brand_name')
              .eq('id', json['medication_id'] as String)
              .maybeSingle();
          if (medicationData != null) {
            medicationName = medicationData['generic_name'] as String? ??
                medicationData['brand_name'] as String?;
          }
        } catch (e) {
          // Ignore if medication not found
        }
        
        // Add names to JSON before parsing
        final jsonWithNames = Map<String, dynamic>.from(json);
        jsonWithNames['patient_name'] = patientName;
        jsonWithNames['medication_name'] = medicationName;
        
        prescriptions.add(_prescriptionFromJson(jsonWithNames));
      }

      return prescriptions;
    } catch (e) {
      throw Exception('Failed to load prescriptions: $e');
    }
  }

  /// Get prescriptions by patient
  Future<List<Prescription>> getPrescriptionsByPatient(String patientId) async {
    try {
      final data = await SupabaseConfig.client
          .from('prescription')
          .select('*')
          .eq('patient_id', patientId)
          .order('created_at', ascending: false);

      // Load medication names
      final prescriptions = <Prescription>[];
      for (final json in data) {
        // Load medication name
        String? medicationName;
        try {
          final medicationData = await SupabaseConfig.client
              .from('medication')
              .select('generic_name, brand_name')
              .eq('id', json['medication_id'] as String)
              .maybeSingle();
          if (medicationData != null) {
            medicationName = medicationData['generic_name'] as String? ??
                medicationData['brand_name'] as String?;
          }
        } catch (e) {
          // Ignore if medication not found
        }

        final jsonWithName = Map<String, dynamic>.from(json);
        jsonWithName['medication_name'] = medicationName;
        prescriptions.add(_prescriptionFromJson(jsonWithName));
      }

      return prescriptions;
    } catch (e) {
      throw Exception('Failed to load patient prescriptions: $e');
    }
  }

  /// Get active prescriptions (pending or partially_filled)
  Future<List<Prescription>> getActivePrescriptions() async {
    try {
      final data = await SupabaseConfig.client
          .from('prescription')
          .select('*')
          .inFilter('status', ['pending', 'partially_filled'])
          .order('created_at', ascending: false);

      return data.map<Prescription>((json) => _prescriptionFromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to load active prescriptions: $e');
    }
  }

  /// Get prescription by ID
  Future<Prescription?> getPrescriptionById(String id) async {
    try {
      final data = await SupabaseConfig.client
          .from('prescription')
          .select('*')
          .eq('id', id)
          .maybeSingle();

      if (data == null) return null;
      
      // Load patient name
      String? patientName;
      try {
        final patientData = await SupabaseConfig.client
            .from('patients')
            .select('name')
            .eq('id', data['patient_id'] as String)
            .maybeSingle();
        patientName = patientData?['name'] as String?;
      } catch (e) {
        // Ignore if patient not found
      }
      
      // Load medication name
      String? medicationName;
      try {
        final medicationData = await SupabaseConfig.client
            .from('medication')
            .select('generic_name, brand_name')
            .eq('id', data['medication_id'] as String)
            .maybeSingle();
        if (medicationData != null) {
          medicationName = medicationData['generic_name'] as String? ??
              medicationData['brand_name'] as String?;
        }
      } catch (e) {
        // Ignore if medication not found
      }
      
      // Add names to JSON before parsing
      final jsonWithNames = Map<String, dynamic>.from(data);
      jsonWithNames['patient_name'] = patientName;
      jsonWithNames['medication_name'] = medicationName;
      
      return _prescriptionFromJson(jsonWithNames);
    } catch (e) {
      throw Exception('Failed to load prescription: $e');
    }
  }

  /// Create a new prescription
  Future<Prescription> createPrescription(Map<String, dynamic> prescriptionData) async {
    try {
      final userId = await SupabaseUtils.getCurrentUserId();
      
      // Add prescriber_id if not present
      if (!prescriptionData.containsKey('prescriber_id')) {
        prescriptionData['prescriber_id'] = userId;
      }
      
      // Convert status enum to string
      if (prescriptionData['status'] is PrescriptionStatus) {
        final status = prescriptionData['status'] as PrescriptionStatus;
        prescriptionData['status'] = _statusToString(status);
      }

      // Create prescription
      final result = await SupabaseConfig.client
          .from('prescription')
          .insert(prescriptionData)
          .select()
          .single();

      return _prescriptionFromJson(result);
    } catch (e) {
      throw Exception('Failed to create prescription: $e');
    }
  }

  /// Update a prescription
  Future<Prescription> updatePrescription(
    String id,
    Map<String, dynamic> prescriptionData,
  ) async {
    try {
      // Convert status enum to string if present
      if (prescriptionData['status'] is PrescriptionStatus) {
        final status = prescriptionData['status'] as PrescriptionStatus;
        prescriptionData['status'] = _statusToString(status);
      }

      // Update prescription
      await SupabaseConfig.client
          .from('prescription')
          .update(prescriptionData)
          .eq('id', id);

      // Fetch updated prescription
      final updatedPrescription = await getPrescriptionById(id);
      if (updatedPrescription == null) {
        throw Exception('Failed to retrieve updated prescription');
      }
      return updatedPrescription;
    } catch (e) {
      throw Exception('Failed to update prescription: $e');
    }
  }

  /// Delete a prescription
  Future<void> deletePrescription(String id) async {
    try {
      await SupabaseConfig.client
          .from('prescription')
          .delete()
          .eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete prescription: $e');
    }
  }

  /// Helper to convert JSON to Prescription
  Prescription _prescriptionFromJson(Map<String, dynamic> json) {
    // Note: Patient and medication names should be loaded separately
    final patientName = json['patient_name'] as String?;
    final medicationName = json['medication_name'] as String?;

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
      patientName: patientName,
      prescriberId: json['prescriber_id'] as String,
      prescriberName: json['prescriber_name'] as String?,
      medicationId: json['medication_id'] as String,
      medicationName: medicationName,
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

  /// Helper to convert PrescriptionStatus to string
  String _statusToString(PrescriptionStatus status) {
    switch (status) {
      case PrescriptionStatus.pending:
        return 'pending';
      case PrescriptionStatus.partiallyFilled:
        return 'partially_filled';
      case PrescriptionStatus.completed:
        return 'completed';
      case PrescriptionStatus.cancelled:
        return 'cancelled';
      case PrescriptionStatus.expired:
        return 'expired';
    }
  }
}