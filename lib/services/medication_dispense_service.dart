import 'package:flmhaiti_fall25team/models/medication_dispense.dart';
import 'package:flmhaiti_fall25team/models/prescription.dart';
import 'package:flmhaiti_fall25team/models/inventory_item.dart';
import 'package:flmhaiti_fall25team/supabase/supabase_config.dart';
import 'package:flmhaiti_fall25team/supabase/supabase_utils.dart';
import 'package:flmhaiti_fall25team/services/inventory_service.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';
import 'package:flmhaiti_fall25team/services/prescription_service.dart';

class MedicationDispenseService {
  static final MedicationDispenseService _instance = MedicationDispenseService._();
  factory MedicationDispenseService() => _instance;
  MedicationDispenseService._();

  /// Get dispensable prescriptions for a patient
  /// Returns prescriptions that are pending/partially_filled and not expired
  Future<List<Prescription>> getDispensablePrescriptions(String patientId) async {
    try {
      final prescriptions = await PrescriptionService().getPrescriptionsByPatient(patientId);
      final now = DateTime.now();
      
      return prescriptions.where((prescription) {
        // Must be pending or partially filled
        if (prescription.status != PrescriptionStatus.pending &&
            prescription.status != PrescriptionStatus.partiallyFilled) {
          return false;
        }
        
        // Must not be expired
        if (prescription.dateExpires != null && now.isAfter(prescription.dateExpires!)) {
          return false;
        }
        
        // Must have remaining quantity to dispense
        final quantityPrescribed = prescription.quantityPrescribed ?? 0;
        final quantityDispensed = prescription.quantityDispensed ?? 0;
        if (quantityDispensed >= quantityPrescribed) {
          return false;
        }
        
        return true;
      }).toList();
    } catch (e) {
      throw Exception('Failed to load dispensable prescriptions: $e');
    }
  }

  /// Get available inventory for a medication (status = available, quantity > 0)
  Future<List<InventoryItem>> getAvailableInventoryForMedication(String medicationId) async {
    try {
      final allInventory = await InventoryService().getInventoryByMedication(medicationId);
      return allInventory.where((item) {
        return item.status == InventoryStatus.available && item.quantityOnHand > 0;
      }).toList();
    } catch (e) {
      throw Exception('Failed to load available inventory: $e');
    }
  }

  /// Calculate total available inventory for a medication
  Future<int> getTotalAvailableInventory(String medicationId) async {
    try {
      final availableInventory = await getAvailableInventoryForMedication(medicationId);
      int total = 0;
      for (final item in availableInventory) {
        total += item.quantityOnHand;
      }
      return total;
    } catch (e) {
      throw Exception('Failed to calculate available inventory: $e');
    }
  }

  /// Dispense medication
  /// Returns the created MedicationDispense record
  Future<MedicationDispense> dispenseMedication({
    required String prescriptionId,
    required String inventoryItemId,
    required double quantityToDispense,
    double? copayAmount,
    String? instructionsGiven,
  }) async {
    try {
      // Get prescription
      final prescription = await PrescriptionService().getPrescriptionById(prescriptionId);
      if (prescription == null) {
        throw Exception('Prescription not found');
      }

      // Validate prescription is dispensable
      final now = DateTime.now();
      if (prescription.status != PrescriptionStatus.pending &&
          prescription.status != PrescriptionStatus.partiallyFilled) {
        throw Exception('Prescription is not in a dispensable status');
      }

      if (prescription.dateExpires != null && now.isAfter(prescription.dateExpires!)) {
        throw Exception('Prescription has expired');
      }

      // Calculate remaining quantity needed
      final quantityPrescribed = prescription.quantityPrescribed ?? 0;
      final quantityDispensed = prescription.quantityDispensed ?? 0;
      final remainingNeeded = quantityPrescribed - quantityDispensed;

      if (quantityToDispense > remainingNeeded) {
        throw Exception(
          'Cannot dispense more than remaining quantity. Remaining: $remainingNeeded',
        );
      }

      // Get inventory item
      final inventoryItem = await InventoryService().getInventoryItemById(inventoryItemId);
      if (inventoryItem == null) {
        throw Exception('Inventory item not found');
      }

      // Validate inventory availability
      if (inventoryItem.medicationId != prescription.medicationId) {
        throw Exception('Inventory item does not match prescription medication');
      }

      if (inventoryItem.status != InventoryStatus.available) {
        throw Exception('Inventory item is not available for dispensing');
      }

      if (inventoryItem.quantityOnHand < quantityToDispense) {
        throw Exception(
          'Insufficient inventory. Available: ${inventoryItem.quantityOnHand}, Requested: $quantityToDispense',
        );
      }

      // Get current user
      final userId = await SupabaseUtils.getCurrentUserId();

      // Create medication_dispense record
      final dispenseData = {
        'inventory_item_id': inventoryItemId,
        'patient_id': prescription.patientId,
        'medication_id': prescription.medicationId,
        'dispensed_by': userId,
        'quantity_dispensed': quantityToDispense,
        'date_time_dispensed': now.toIso8601String(),
        'copay_amount': copayAmount,
        'instructions_given': instructionsGiven,
      };

      final dispenseResult = await SupabaseConfig.client
          .from('medication_dispense')
          .insert(dispenseData)
          .select()
          .single();

      // Update inventory item (decrease quantity)
      final newQuantity = inventoryItem.quantityOnHand - quantityToDispense.toInt();
      await InventoryService().updateInventoryItem(
        inventoryItemId,
        {'quantity_on_hand': newQuantity},
      );

      // Update medication total_inventory_quantity (via InventoryService which handles this)
      await MedicationService().updateTotalInventoryQuantity(prescription.medicationId);

      // Update prescription
      final newQuantityDispensed = (quantityDispensed + quantityToDispense);
      PrescriptionStatus newStatus;
      if (newQuantityDispensed >= quantityPrescribed) {
        newStatus = PrescriptionStatus.completed;
      } else {
        newStatus = PrescriptionStatus.partiallyFilled;
      }

      await PrescriptionService().updatePrescription(
        prescriptionId,
        {
          'quantity_dispensed': newQuantityDispensed,
          'status': newStatus,
        },
      );

      // Load names for display
      String? patientName;
      String? medicationName;
      String? inventoryBatchLot;
      String? dispensedByName;

      try {
        final patientData = await SupabaseConfig.client
            .from('patients')
            .select('name')
            .eq('id', prescription.patientId)
            .maybeSingle();
        patientName = patientData?['name'] as String?;
      } catch (e) {
        // Ignore
      }

      try {
        final medicationData = await SupabaseConfig.client
            .from('medication')
            .select('generic_name, brand_name')
            .eq('id', prescription.medicationId)
            .maybeSingle();
        if (medicationData != null) {
          medicationName = medicationData['generic_name'] as String? ??
              medicationData['brand_name'] as String?;
        }
      } catch (e) {
        // Ignore
      }

      inventoryBatchLot = inventoryItem.batchLotNumber;

      try {
        final userData = await SupabaseConfig.client
            .from('users')
            .select('name')
            .eq('id', userId)
            .maybeSingle();
        dispensedByName = userData?['name'] as String?;
      } catch (e) {
        // Ignore
      }

      final jsonWithNames = Map<String, dynamic>.from(dispenseResult);
      jsonWithNames['patient_name'] = patientName;
      jsonWithNames['medication_name'] = medicationName;
      jsonWithNames['inventory_item_batch_lot'] = inventoryBatchLot;
      jsonWithNames['dispensed_by_name'] = dispensedByName;

      return MedicationDispense.fromJson(jsonWithNames);
    } catch (e) {
      throw Exception('Failed to dispense medication: $e');
    }
  }

  /// Get all dispense records
  Future<List<MedicationDispense>> getAllDispenses() async {
    try {
      final data = await SupabaseConfig.client
          .from('medication_dispense')
          .select('*')
          .order('date_time_dispensed', ascending: false);

      // Load names
      final dispenses = <MedicationDispense>[];
      for (final json in data) {
        String? patientName;
        String? medicationName;
        String? inventoryBatchLot;
        String? dispensedByName;

        try {
          final patientData = await SupabaseConfig.client
              .from('patients')
              .select('name')
              .eq('id', json['patient_id'] as String)
              .maybeSingle();
          patientName = patientData?['name'] as String?;
        } catch (e) {
          // Ignore
        }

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
          // Ignore
        }

        try {
          final inventoryData = await SupabaseConfig.client
              .from('inventory_item')
              .select('batch_lot_number')
              .eq('id', json['inventory_item_id'] as String)
              .maybeSingle();
          inventoryBatchLot = inventoryData?['batch_lot_number'] as String?;
        } catch (e) {
          // Ignore
        }

        try {
          final userData = await SupabaseConfig.client
              .from('users')
              .select('name')
              .eq('id', json['dispensed_by'] as String)
              .maybeSingle();
          dispensedByName = userData?['name'] as String?;
        } catch (e) {
          // Ignore
        }

        final jsonWithNames = Map<String, dynamic>.from(json);
        jsonWithNames['patient_name'] = patientName;
        jsonWithNames['medication_name'] = medicationName;
        jsonWithNames['inventory_item_batch_lot'] = inventoryBatchLot;
        jsonWithNames['dispensed_by_name'] = dispensedByName;

        dispenses.add(MedicationDispense.fromJson(jsonWithNames));
      }

      return dispenses;
    } catch (e) {
      throw Exception('Failed to load dispense records: $e');
    }
  }
}

