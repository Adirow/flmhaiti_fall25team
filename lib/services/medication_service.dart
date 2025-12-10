import 'package:flmhaiti_fall25team/models/medication.dart';
import 'package:flmhaiti_fall25team/supabase/supabase_config.dart';

class MedicationService {
  static final MedicationService _instance = MedicationService._();
  factory MedicationService() => _instance;
  MedicationService._();

  /// Get all medications
  Future<List<Medication>> getAllMedications() async {
    try {
      final data = await SupabaseConfig.client
          .from('medication')
          .select('*')
          .order('generic_name', ascending: true);

      return data.map<Medication>((json) => Medication.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to load medications: $e');
    }
  }

  /// Get active medications only
  Future<List<Medication>> getActiveMedications() async {
    try {
      final data = await SupabaseConfig.client
          .from('medication')
          .select('*')
          .eq('active', true)
          .order('generic_name', ascending: true);

      return data.map<Medication>((json) => Medication.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to load active medications: $e');
    }
  }

  /// Get a specific medication by ID
  Future<Medication?> getMedicationById(String id) async {
    try {
      final data = await SupabaseConfig.client
          .from('medication')
          .select('*')
          .eq('id', id)
          .maybeSingle();

      return data != null ? Medication.fromJson(data) : null;
    } catch (e) {
      throw Exception('Failed to load medication: $e');
    }
  }

  /// Search medications by generic name or brand name
  Future<List<Medication>> searchMedications(String query) async {
    try {
      if (query.trim().isEmpty) {
        return await getAllMedications();
      }

      final data = await SupabaseConfig.client
          .from('medication')
          .select('*')
          .or('generic_name.ilike.%$query%,brand_name.ilike.%$query%')
          .order('generic_name', ascending: true);

      return data.map<Medication>((json) => Medication.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to search medications: $e');
    }
  }

  /// Create a new medication
  Future<Medication> createMedication(Map<String, dynamic> medicationData) async {
    try {
      final result = await SupabaseConfig.client
          .from('medication')
          .insert(medicationData)
          .select()
          .single();

      return Medication.fromJson(result);
    } catch (e) {
      throw Exception('Failed to create medication: $e');
    }
  }

  /// Update an existing medication
  Future<Medication> updateMedication(
    String id,
    Map<String, dynamic> medicationData,
  ) async {
    try {
      final result = await SupabaseConfig.client
          .from('medication')
          .update(medicationData)
          .eq('id', id)
          .select()
          .single();

      return Medication.fromJson(result);
    } catch (e) {
      throw Exception('Failed to update medication: $e');
    }
  }

  /// Delete a medication
  Future<void> deleteMedication(String id) async {
    try {
      await SupabaseConfig.client.from('medication').delete().eq('id', id);
    } catch (e) {
      throw Exception('Failed to delete medication: $e');
    }
  }

  /// Update total inventory quantity for a medication
  /// This is called automatically when inventory items are created/updated/deleted
  /// Calculates total quantity from all inventory items (regardless of status)
  Future<void> updateTotalInventoryQuantity(String medicationId) async {
    try {
      // Calculate total from inventory_item table
      // Sum all quantities regardless of status (includes available, expired, damaged, etc.)
      final inventoryData = await SupabaseConfig.client
          .from('inventory_item')
          .select('quantity_on_hand')
          .eq('medication_id', medicationId);

      int total = 0;
      for (final item in inventoryData) {
        total += (item['quantity_on_hand'] as int? ?? 0);
      }

      // Update medication table
      await SupabaseConfig.client
          .from('medication')
          .update({'total_inventory_quantity': total})
          .eq('id', medicationId);
    } catch (e) {
      throw Exception('Failed to update total inventory quantity: $e');
    }
  }

  /// Get medications that need reorder (total_inventory_quantity <= min_quantity)
  Future<List<Medication>> getMedicationsNeedingReorder() async {
    try {
      final allMedications = await getAllMedications();
      return allMedications.where((medication) {
        if (medication.minQuantity == null) return false;
        return medication.totalInventoryQuantity <= medication.minQuantity!;
      }).toList();
    } catch (e) {
      throw Exception('Failed to load medications needing reorder: $e');
    }
  }
}
