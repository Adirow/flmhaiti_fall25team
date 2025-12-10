import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flmhaiti_fall25team/models/inventory_item.dart';
import 'package:flmhaiti_fall25team/services/inventory_service.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';
import 'package:flmhaiti_fall25team/models/medication.dart';

class AdjustInventoryScreen extends StatefulWidget {
  final InventoryItem inventoryItem;

  const AdjustInventoryScreen({
    super.key,
    required this.inventoryItem,
  });

  @override
  State<AdjustInventoryScreen> createState() => _AdjustInventoryScreenState();
}

class _AdjustInventoryScreenState extends State<AdjustInventoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _inventoryService = InventoryService();
  final _medicationService = MedicationService();
  final _quantityController = TextEditingController();
  final _adjustmentReasonController = TextEditingController();
  
  bool _isLoading = false;
  InventoryStatus _selectedStatus = InventoryStatus.available;
  Medication? _medication;

  @override
  void initState() {
    super.initState();
    _quantityController.text = widget.inventoryItem.quantityOnHand.toString();
    _selectedStatus = widget.inventoryItem.status;
    _loadMedicationDetails();
  }

  Future<void> _loadMedicationDetails() async {
    try {
      final medication = await _medicationService.getMedicationById(widget.inventoryItem.medicationId);
      setState(() {
        _medication = medication;
      });
    } catch (e) {
      // Ignore error
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _adjustmentReasonController.dispose();
    super.dispose();
  }

  Color _getStatusColor(InventoryStatus status, ColorScheme colorScheme) {
    switch (status) {
      case InventoryStatus.available:
        return Colors.green;
      case InventoryStatus.expired:
        return Colors.red;
      case InventoryStatus.quarantined:
        return Colors.orange;
      case InventoryStatus.recalled:
        return Colors.deepOrange;
      case InventoryStatus.damaged:
        return Colors.brown;
      case InventoryStatus.reserved:
        return Colors.blue;
    }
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

  Future<void> _saveAdjustment() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final newQuantity = int.tryParse(_quantityController.text.trim());
      if (newQuantity == null || newQuantity < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid quantity')),
        );
        setState(() => _isLoading = false);
        return;
      }

      final adjustmentData = {
        'quantity_on_hand': newQuantity,
        'status': _statusToString(_selectedStatus),
      };

      await _inventoryService.updateInventoryItem(
        widget.inventoryItem.id,
        adjustmentData,
      );

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Inventory adjusted successfully'),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dateFormat = DateFormat('MMM dd, yyyy');
    final item = widget.inventoryItem;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Adjust Inventory'),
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
                'Adjust Inventory Item',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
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
                        'Only quantity on hand, status, and adjustment notes can be modified. Other fields are locked.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Read-only Information Section
              Text(
                'Item Information (Read-Only)',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.medication, color: colorScheme.primary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Medication',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${item.medicationName ?? 'Unknown'}${item.medicationBrandName != null && item.medicationBrandName != item.medicationName ? ' (${item.medicationBrandName})' : ''}',
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (item.batchLotNumber != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.inventory_2, color: colorScheme.primary, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Batch/Lot Number',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.batchLotNumber!,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (item.expirationDate != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.calendar_today, color: colorScheme.primary, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Expiration Date',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    dateFormat.format(item.expirationDate!),
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (item.dateReceived != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.event, color: colorScheme.primary, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Date Received',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    dateFormat.format(item.dateReceived!),
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (item.storageLocation != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.location_on, color: colorScheme.primary, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Storage Location',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.storageLocation!,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (item.unitCost != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.attach_money, color: colorScheme.primary, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Unit Cost',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '\$${item.unitCost!.toStringAsFixed(2)}',
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Editable Fields Section
              Text(
                'Adjustment Fields',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Current Quantity Display
              Card(
                elevation: 1,
                color: colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.numbers, color: colorScheme.primary, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Current Quantity',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.quantityOnHand}${_medication?.dispensingUnit != null ? ' ${_medication!.dispensingUnit}' : ''}',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // New Quantity
              TextFormField(
                controller: _quantityController,
                decoration: InputDecoration(
                  labelText: 'New Quantity on Hand *',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.edit),
                  hintText: 'Enter new quantity',
                  suffixText: _medication?.dispensingUnit,
                  helperText: 'Enter the corrected quantity',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Quantity is required';
                  }
                  final quantity = int.tryParse(value.trim());
                  if (quantity == null || quantity < 0) {
                    return 'Please enter a valid number (0 or greater)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Status
              DropdownButtonFormField<InventoryStatus>(
                value: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Status *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.flag),
                  helperText: 'Select the current status of this inventory item',
                ),
                items: InventoryStatus.values.map((status) {
                  final statusColor = _getStatusColor(status, colorScheme);
                  return DropdownMenuItem(
                    value: status,
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(_getStatusLabel(status)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedStatus = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Adjustment Reason/Notes
              TextFormField(
                controller: _adjustmentReasonController,
                decoration: const InputDecoration(
                  labelText: 'Adjustment Reason / Notes',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                  hintText: 'Document why this adjustment was made (e.g., damaged items, found discrepancy, etc.)',
                  helperText: 'Optional: Record the reason for this inventory adjustment',
                ),
                maxLines: 4,
              ),
              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveAdjustment,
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
                      : const Text(
                          'Save Adjustment',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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

