import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flmhaiti_fall25team/models/inventory_item.dart';
import 'package:flmhaiti_fall25team/models/medication.dart';
import 'package:flmhaiti_fall25team/services/inventory_service.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';

class AddInventoryItemScreen extends StatefulWidget {
  final InventoryItem? inventoryItem; // If provided, we're editing

  const AddInventoryItemScreen({super.key, this.inventoryItem});

  @override
  State<AddInventoryItemScreen> createState() => _AddInventoryItemScreenState();
}

class _AddInventoryItemScreenState extends State<AddInventoryItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _inventoryService = InventoryService();
  final _medicationService = MedicationService();
  bool _isLoading = false;
  bool _isLoadingData = true;

  // Controllers
  final _batchLotNumberController = TextEditingController();
  final _quantityOnHandController = TextEditingController();
  final _unitCostController = TextEditingController();
  final _storageLocationController = TextEditingController();
  final _reorderPointController = TextEditingController();

  // Dropdowns
  String? _selectedMedicationId;
  List<Medication> _medications = [];
  Medication? _selectedMedication; // Store selected medication details

  // Dates
  DateTime? _expirationDate;
  DateTime? _dateReceived;

  // Status
  InventoryStatus _status = InventoryStatus.available;

  @override
  void initState() {
    super.initState();
    _loadData();
    if (widget.inventoryItem != null) {
      _populateForm(widget.inventoryItem!);
    } else {
      // Default date_received to today for new items
      _dateReceived = DateTime.now();
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoadingData = true);
    try {
      final medications = await _medicationService.getActiveMedications();
      setState(() {
        _medications = medications;
        _isLoadingData = false;
      });
    } catch (e) {
      setState(() => _isLoadingData = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  void _populateForm(InventoryItem inventoryItem) async {
    _selectedMedicationId = inventoryItem.medicationId;
    _batchLotNumberController.text = inventoryItem.batchLotNumber ?? '';
    _expirationDate = inventoryItem.expirationDate;
    _quantityOnHandController.text = inventoryItem.quantityOnHand.toString();
    _unitCostController.text = inventoryItem.unitCost?.toString() ?? '';
    _dateReceived = inventoryItem.dateReceived;
    _storageLocationController.text = inventoryItem.storageLocation ?? '';
    _reorderPointController.text = inventoryItem.reorderPoint?.toString() ?? '';
    _status = inventoryItem.status;
    
    // Load medication details to show dispensing unit
    if (_selectedMedicationId != null) {
      try {
        final medication = await _medicationService.getMedicationById(_selectedMedicationId!);
        if (medication != null) {
          setState(() {
            _selectedMedication = medication;
          });
        }
      } catch (e) {
        // Ignore error
      }
    }
  }

  @override
  void dispose() {
    _batchLotNumberController.dispose();
    _quantityOnHandController.dispose();
    _unitCostController.dispose();
    _storageLocationController.dispose();
    _reorderPointController.dispose();
    super.dispose();
  }

  String _getStatusLabel(InventoryStatus status) {
    switch (status) {
      case InventoryStatus.available:
        return 'Available';
      case InventoryStatus.expired:
        return 'Expired';
      case InventoryStatus.quarantined:
        return 'Quarantined';
      case InventoryStatus.recalled:
        return 'Recalled';
      case InventoryStatus.damaged:
        return 'Damaged';
      case InventoryStatus.reserved:
        return 'Reserved';
    }
  }

  String _formatUnit(String? unit) {
    if (unit == null || unit.isEmpty) return '';
    // Capitalize first letter and handle underscores
    return unit.split('_').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  Future<void> _saveInventoryItem() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedMedicationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a medication')),
      );
      return;
    }

    final quantityOnHand = int.tryParse(_quantityOnHandController.text.trim());
    if (quantityOnHand == null || quantityOnHand <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid quantity')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final inventoryData = {
        'medication_id': _selectedMedicationId,
        'batch_lot_number': _batchLotNumberController.text.trim().isEmpty
            ? null
            : _batchLotNumberController.text.trim(),
        'expiration_date': _expirationDate?.toIso8601String().split('T')[0],
        'quantity_on_hand': quantityOnHand,
        'unit_cost': _unitCostController.text.trim().isEmpty
            ? null
            : double.tryParse(_unitCostController.text.trim()),
        'date_received': _dateReceived?.toIso8601String().split('T')[0],
        'storage_location': _storageLocationController.text.trim().isEmpty
            ? null
            : _storageLocationController.text.trim(),
        'reorder_point': _reorderPointController.text.trim().isEmpty
            ? null
            : int.tryParse(_reorderPointController.text.trim()),
      };

      if (widget.inventoryItem != null) {
        // For updates, include status
        inventoryData['status'] = _status;
        await _inventoryService.updateInventoryItem(
          widget.inventoryItem!.id,
          inventoryData,
        );
      } else {
        // For new items, don't include status - service will default to 'available'
        await _inventoryService.createInventoryItem(inventoryData);
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.inventoryItem != null
                  ? 'Inventory item updated successfully'
                  : 'Inventory item added successfully',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (_isLoadingData) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          title: Text(widget.inventoryItem != null
              ? 'Edit Inventory Item'
              : 'Receive Inventory'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(widget.inventoryItem != null
            ? 'Edit Inventory Item'
            : 'Receive Inventory'),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.inventoryItem != null
                    ? 'Edit Inventory Item'
                    : 'Receive New Inventory',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.inventoryItem != null
                    ? 'Update inventory item details'
                    : 'Record new medication received into inventory',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 32),

              // Medication Selection
              DropdownButtonFormField<String>(
                value: _selectedMedicationId,
                decoration: const InputDecoration(
                  labelText: 'Medication *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.medication),
                ),
                items: _medications.map((medication) {
                  return DropdownMenuItem(
                    value: medication.id,
                    child: Text(
                      medication.genericName ?? medication.brandName ?? 'Unknown',
                    ),
                  );
                }).toList(),
                onChanged: (value) async {
                  setState(() {
                    _selectedMedicationId = value;
                    _selectedMedication = null; // Reset until loaded
                  });
                  
                  // Load medication details to show dispensing unit
                  if (value != null) {
                    try {
                      final medication = await _medicationService.getMedicationById(value);
                      if (mounted) {
                        setState(() {
                          _selectedMedication = medication;
                        });
                      }
                    } catch (e) {
                      // Ignore error
                    }
                  }
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a medication';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Batch/Lot Number
              TextFormField(
                controller: _batchLotNumberController,
                decoration: const InputDecoration(
                  labelText: 'Batch/Lot Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.qr_code),
                  hintText: 'e.g., LOT-2024-001',
                ),
              ),
              const SizedBox(height: 16),

              // Quantity on Hand
              TextFormField(
                controller: _quantityOnHandController,
                decoration: InputDecoration(
                  labelText: _selectedMedication?.dispensingUnit != null
                      ? 'Quantity Received (${_formatUnit(_selectedMedication!.dispensingUnit)}) *'
                      : 'Quantity Received *',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.inventory_2),
                  hintText: _selectedMedication?.dispensingUnit != null
                      ? 'e.g., 100 ${_formatUnit(_selectedMedication!.dispensingUnit)}'
                      : 'e.g., 100',
                  helperText: _selectedMedication?.dispensingUnit != null
                      ? 'Unit: ${_formatUnit(_selectedMedication!.dispensingUnit)}'
                      : 'Select a medication to see the unit type',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter quantity';
                  }
                  final quantity = int.tryParse(value.trim());
                  if (quantity == null || quantity <= 0) {
                    return 'Please enter a valid quantity';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Unit Cost
              TextFormField(
                controller: _unitCostController,
                decoration: const InputDecoration(
                  labelText: 'Unit Cost',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                  hintText: 'e.g., 5.50',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    if (double.tryParse(value) == null) {
                      return 'Please enter a valid number';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Date Received
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _dateReceived ?? DateTime.now(),
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() {
                      _dateReceived = date;
                    });
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date Received',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    _dateReceived != null
                        ? DateFormat('MMM dd, yyyy').format(_dateReceived!)
                        : 'Select date received',
                    style: TextStyle(
                      color: _dateReceived != null
                          ? colorScheme.onSurface
                          : colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Expiration Date
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _expirationDate ?? DateTime.now().add(const Duration(days: 365)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (date != null) {
                    setState(() {
                      _expirationDate = date;
                    });
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Expiration Date',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.event_busy),
                  ),
                  child: Text(
                    _expirationDate != null
                        ? DateFormat('MMM dd, yyyy').format(_expirationDate!)
                        : 'Select expiration date (optional)',
                    style: TextStyle(
                      color: _expirationDate != null
                          ? colorScheme.onSurface
                          : colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Storage Location
              TextFormField(
                controller: _storageLocationController,
                decoration: const InputDecoration(
                  labelText: 'Storage Location',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.warehouse),
                  hintText: 'e.g., Shelf A-1, Refrigerator',
                ),
              ),
              const SizedBox(height: 16),

              // Reorder Point
              TextFormField(
                controller: _reorderPointController,
                decoration: InputDecoration(
                  labelText: _selectedMedication?.dispensingUnit != null
                      ? 'Reorder Point (${_formatUnit(_selectedMedication!.dispensingUnit)})'
                      : 'Reorder Point',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.warning),
                  hintText: _selectedMedication?.dispensingUnit != null
                      ? 'Alert when quantity reaches this level in ${_formatUnit(_selectedMedication!.dispensingUnit)}'
                      : 'Alert when quantity reaches this level',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    if (int.tryParse(value) == null) {
                      return 'Please enter a valid number';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Status (only show when editing)
              if (widget.inventoryItem != null) ...[
                DropdownButtonFormField<InventoryStatus>(
                  value: _status,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.info),
                  ),
                  items: InventoryStatus.values.map((status) {
                    return DropdownMenuItem(
                      value: status,
                      child: Text(_getStatusLabel(status)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _status = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
              ] else ...[
                // Info box for new items
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'New inventory items are automatically created with "Available" status. You can change the status later when editing.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 16),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveInventoryItem,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          widget.inventoryItem != null
                              ? 'Update Inventory Item'
                              : 'Receive Inventory',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

