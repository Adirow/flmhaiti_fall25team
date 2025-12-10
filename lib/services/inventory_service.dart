import 'package:flmhaiti_fall25team/models/inventory_item.dart';
import 'package:flmhaiti_fall25team/supabase/supabase_config.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';

class InventoryService {
  static final InventoryService _instance = InventoryService._();
  factory InventoryService() => _instance;
  InventoryService._();

  /// Get all inventory items
  Future<List<InventoryItem>> getAllInventoryItems() async {
    try {
      final data = await SupabaseConfig.client
          .from('inventory_item')
          .select('*')
          .order('created_at', ascending: false);

      // Load medication names separately
      final inventoryItems = <InventoryItem>[];
      for (final json in data) {
        // Load medication name and brand name
        String? medicationName;
        String? medicationBrandName;
        try {
          final medicationData = await SupabaseConfig.client
              .from('medication')
              .select('generic_name, brand_name')
              .eq('id', json['medication_id'] as String)
              .maybeSingle();
          if (medicationData != null) {
            medicationName = medicationData['generic_name'] as String? ??
                medicationData['brand_name'] as String?;
            medicationBrandName = medicationData['brand_name'] as String?;
          }
        } catch (e) {
          // Ignore if medication not found
        }

        // Add names to JSON before parsing
        final jsonWithName = Map<String, dynamic>.from(json);
        jsonWithName['medication_name'] = medicationName;
        jsonWithName['medication_brand_name'] = medicationBrandName;

        inventoryItems.add(_inventoryItemFromJson(jsonWithName));
      }

      return inventoryItems;
    } catch (e) {
      throw Exception('Failed to load inventory items: $e');
    }
  }

  /// Get inventory items by medication
  Future<List<InventoryItem>> getInventoryByMedication(String medicationId) async {
    try {
      final data = await SupabaseConfig.client
          .from('inventory_item')
          .select('*')
          .eq('medication_id', medicationId)
          .order('expiration_date', ascending: true);

      return data.map<InventoryItem>((json) => _inventoryItemFromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to load inventory by medication: $e');
    }
  }

  /// Get available inventory items (status = available)
  Future<List<InventoryItem>> getAvailableInventory() async {
    try {
      final data = await SupabaseConfig.client
          .from('inventory_item')
          .select('*')
          .eq('status', 'available')
          .gt('quantity_on_hand', 0)
          .order('expiration_date', ascending: true);

      // Load medication names
      final inventoryItems = <InventoryItem>[];
      for (final json in data) {
        String? medicationName;
        String? medicationBrandName;
        try {
          final medicationData = await SupabaseConfig.client
              .from('medication')
              .select('generic_name, brand_name')
              .eq('id', json['medication_id'] as String)
              .maybeSingle();
          if (medicationData != null) {
            medicationName = medicationData['generic_name'] as String? ??
                medicationData['brand_name'] as String?;
            medicationBrandName = medicationData['brand_name'] as String?;
          }
        } catch (e) {
          // Ignore if medication not found
        }

        final jsonWithName = Map<String, dynamic>.from(json);
        jsonWithName['medication_name'] = medicationName;
        jsonWithName['medication_brand_name'] = medicationBrandName;
        inventoryItems.add(_inventoryItemFromJson(jsonWithName));
      }

      return inventoryItems;
    } catch (e) {
      throw Exception('Failed to load available inventory: $e');
    }
  }

  /// Get inventory items that are low on stock
  Future<List<InventoryItem>> getLowStockItems() async {
    try {
      final allItems = await getAllInventoryItems();
      return allItems.where((item) => item.isLowStock).toList();
    } catch (e) {
      throw Exception('Failed to load low stock items: $e');
    }
  }

  /// Get expired inventory items
  Future<List<InventoryItem>> getExpiredItems() async {
    try {
      final data = await SupabaseConfig.client
          .from('inventory_item')
          .select('*')
          .lt('expiration_date', DateTime.now().toIso8601String().split('T')[0])
          .order('expiration_date', ascending: true);

      // Load medication names
      final inventoryItems = <InventoryItem>[];
      for (final json in data) {
        String? medicationName;
        String? medicationBrandName;
        try {
          final medicationData = await SupabaseConfig.client
              .from('medication')
              .select('generic_name, brand_name')
              .eq('id', json['medication_id'] as String)
              .maybeSingle();
          if (medicationData != null) {
            medicationName = medicationData['generic_name'] as String? ??
                medicationData['brand_name'] as String?;
            medicationBrandName = medicationData['brand_name'] as String?;
          }
        } catch (e) {
          // Ignore if medication not found
        }

        final jsonWithName = Map<String, dynamic>.from(json);
        jsonWithName['medication_name'] = medicationName;
        jsonWithName['medication_brand_name'] = medicationBrandName;
        inventoryItems.add(_inventoryItemFromJson(jsonWithName));
      }

      return inventoryItems;
    } catch (e) {
      throw Exception('Failed to load expired items: $e');
    }
  }

  /// Get inventory items that are about to expire (within next week) or already expired
  Future<List<InventoryItem>> getExpiringOrExpiredItems() async {
    try {
      final now = DateTime.now();
      final nextWeek = now.add(const Duration(days: 7));
      final nextWeekStr = nextWeek.toIso8601String().split('T')[0];

      // Get items expiring within next week (including today and expired)
      final data = await SupabaseConfig.client
          .from('inventory_item')
          .select('*')
          .lte('expiration_date', nextWeekStr)
          .not('expiration_date', 'is', null)
          .order('expiration_date', ascending: true);

      // Load medication names
      final inventoryItems = <InventoryItem>[];
      for (final json in data) {
        String? medicationName;
        String? medicationBrandName;
        try {
          final medicationData = await SupabaseConfig.client
              .from('medication')
              .select('generic_name, brand_name')
              .eq('id', json['medication_id'] as String)
              .maybeSingle();
          if (medicationData != null) {
            medicationName = medicationData['generic_name'] as String? ??
                medicationData['brand_name'] as String?;
            medicationBrandName = medicationData['brand_name'] as String?;
          }
        } catch (e) {
          // Ignore if medication not found
        }

        final jsonWithName = Map<String, dynamic>.from(json);
        jsonWithName['medication_name'] = medicationName;
        jsonWithName['medication_brand_name'] = medicationBrandName;
        inventoryItems.add(_inventoryItemFromJson(jsonWithName));
      }

      return inventoryItems;
    } catch (e) {
      throw Exception('Failed to load expiring items: $e');
    }
  }

  /// Get inventory item by ID
  Future<InventoryItem?> getInventoryItemById(String id) async {
    try {
      final data = await SupabaseConfig.client
          .from('inventory_item')
          .select('*')
          .eq('id', id)
          .maybeSingle();

      if (data == null) return null;

      // Load medication name and brand name
      String? medicationName;
      String? medicationBrandName;
      try {
        final medicationData = await SupabaseConfig.client
            .from('medication')
            .select('generic_name, brand_name')
            .eq('id', data['medication_id'] as String)
            .maybeSingle();
        if (medicationData != null) {
          medicationName = medicationData['generic_name'] as String? ??
              medicationData['brand_name'] as String?;
          medicationBrandName = medicationData['brand_name'] as String?;
        }
      } catch (e) {
        // Ignore if medication not found
      }

      final jsonWithName = Map<String, dynamic>.from(data);
      jsonWithName['medication_name'] = medicationName;
      jsonWithName['medication_brand_name'] = medicationBrandName;

      return _inventoryItemFromJson(jsonWithName);
    } catch (e) {
      throw Exception('Failed to load inventory item: $e');
    }
  }

  /// Create a new inventory item (receive new inventory)
  Future<InventoryItem> createInventoryItem(Map<String, dynamic> inventoryData) async {
    try {
      // Convert status enum to string if present
      if (inventoryData['status'] is InventoryStatus) {
        final status = inventoryData['status'] as InventoryStatus;
        inventoryData['status'] = _statusToString(status);
      } else if (inventoryData['status'] is String) {
        // Already a string, keep it
        // But ensure it's a valid status
        final statusStr = inventoryData['status'] as String;
        if (!['available', 'expired', 'quarantined', 'recalled', 'damaged', 'reserved'].contains(statusStr)) {
          inventoryData['status'] = 'available';
        }
      } else {
        // No status provided or invalid type - default to 'available'
        inventoryData['status'] = 'available';
      }

      final result = await SupabaseConfig.client
          .from('inventory_item')
          .insert(inventoryData)
          .select()
          .single();

      // Load medication name
      String? medicationName;
      try {
        final medicationData = await SupabaseConfig.client
            .from('medication')
            .select('generic_name, brand_name')
            .eq('id', result['medication_id'] as String)
            .maybeSingle();
        if (medicationData != null) {
          medicationName = medicationData['generic_name'] as String? ??
              medicationData['brand_name'] as String?;
        }
      } catch (e) {
        // Ignore if medication not found
      }

      final jsonWithName = Map<String, dynamic>.from(result);
      jsonWithName['medication_name'] = medicationName;

      final inventoryItem = _inventoryItemFromJson(jsonWithName);

      // Update medication's total inventory quantity
      try {
        await MedicationService().updateTotalInventoryQuantity(inventoryItem.medicationId);
      } catch (e) {
        // Log error but don't fail the operation
        print('Warning: Failed to update medication total inventory: $e');
      }

      return inventoryItem;
    } catch (e) {
      throw Exception('Failed to create inventory item: $e');
    }
  }

  /// Update an inventory item
  Future<InventoryItem> updateInventoryItem(
    String id,
    Map<String, dynamic> inventoryData,
  ) async {
    try {
      // Get the medication_id before updating (in case it changes)
      final existingItem = await getInventoryItemById(id);
      final medicationId = existingItem?.medicationId;

      // Convert status enum to string if present
      if (inventoryData['status'] is InventoryStatus) {
        final status = inventoryData['status'] as InventoryStatus;
        inventoryData['status'] = _statusToString(status);
      }

      await SupabaseConfig.client
          .from('inventory_item')
          .update(inventoryData)
          .eq('id', id);

      // Fetch updated item
      final updatedItem = await getInventoryItemById(id);
      if (updatedItem == null) {
        throw Exception('Failed to retrieve updated inventory item');
      }

      // Update medication's total inventory quantity
      // This recalculates the total from all inventory items for this medication
      // and updates the medication's total_inventory_quantity field
      if (medicationId != null) {
        try {
          await MedicationService().updateTotalInventoryQuantity(medicationId);
        } catch (e) {
          // Log error and re-throw to ensure caller knows about the issue
          print('Error: Failed to update medication total inventory: $e');
          throw Exception('Inventory item updated, but failed to update medication total: $e');
        }
      }

      return updatedItem;
    } catch (e) {
      throw Exception('Failed to update inventory item: $e');
    }
  }

  /// Delete an inventory item
  Future<void> deleteInventoryItem(String id) async {
    try {
      // Get the medication_id before deleting
      final existingItem = await getInventoryItemById(id);
      final medicationId = existingItem?.medicationId;

      await SupabaseConfig.client
          .from('inventory_item')
          .delete()
          .eq('id', id);

      // Update medication's total inventory quantity
      if (medicationId != null) {
        try {
          await MedicationService().updateTotalInventoryQuantity(medicationId);
        } catch (e) {
          // Log error but don't fail the operation
          print('Warning: Failed to update medication total inventory: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to delete inventory item: $e');
    }
  }

  /// Helper to convert JSON to InventoryItem
  InventoryItem _inventoryItemFromJson(Map<String, dynamic> json) {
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

  /// Helper to convert InventoryStatus to string
  String _statusToString(InventoryStatus status) {
    switch (status) {
      case InventoryStatus.available:
        return 'available';
      case InventoryStatus.expired:
        return 'expired';
      case InventoryStatus.quarantined:
        return 'quarantined';
      case InventoryStatus.recalled:
        return 'recalled';
      case InventoryStatus.damaged:
        return 'damaged';
      case InventoryStatus.reserved:
        return 'reserved';
    }
  }
}

