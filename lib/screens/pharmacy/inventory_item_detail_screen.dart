import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flmhaiti_fall25team/models/inventory_item.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';
import 'package:flmhaiti_fall25team/models/medication.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/adjust_inventory_screen.dart';

class InventoryItemDetailScreen extends StatefulWidget {
  final InventoryItem inventoryItem;

  const InventoryItemDetailScreen({
    super.key,
    required this.inventoryItem,
  });

  @override
  State<InventoryItemDetailScreen> createState() => _InventoryItemDetailScreenState();
}

class _InventoryItemDetailScreenState extends State<InventoryItemDetailScreen> {
  final _medicationService = MedicationService();
  Medication? _medication;
  bool _isLoadingMedication = true;

  @override
  void initState() {
    super.initState();
    _loadMedicationDetails();
  }

  Future<void> _loadMedicationDetails() async {
    try {
      final medication = await _medicationService.getMedicationById(widget.inventoryItem.medicationId);
      setState(() {
        _medication = medication;
        _isLoadingMedication = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingMedication = false;
      });
    }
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dateFormat = DateFormat('MMM dd, yyyy');
    final item = widget.inventoryItem;
    final statusColor = _getStatusColor(item.status, colorScheme);
    final isLowStock = item.isLowStock;
    final isExpired = item.isExpired;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Inventory Item Details'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdjustInventoryScreen(inventoryItem: widget.inventoryItem),
                ),
              );
              if (result == true && mounted) {
                Navigator.pop(context, true); // Return to list and refresh
              }
            },
            tooltip: 'Adjust Inventory',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.inventory_2,
                            color: colorScheme.primary,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.medicationName ?? 'Unknown Medication'}${item.medicationBrandName != null && item.medicationBrandName != item.medicationName ? ' (${item.medicationBrandName})' : ''}',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _getStatusLabel(item.status),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                  if (isLowStock)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Low Stock',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.orange,
                                        ),
                                      ),
                                    ),
                                  if (isExpired)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.red.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Expired',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Details Section
            Text(
              'Details',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Quantity
            _DetailCard(
              icon: Icons.numbers,
              label: 'Quantity on Hand',
              value: '${item.quantityOnHand}${_medication?.dispensingUnit != null ? ' ${_medication!.dispensingUnit}' : ''}',
              color: isLowStock ? Colors.orange : colorScheme.primary,
            ),
            const SizedBox(height: 12),

            // Medication Information
            if (_isLoadingMedication)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (_medication != null) ...[
              Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Medication Information',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_medication!.genericName != null)
                        _DetailRow(
                          icon: Icons.medication,
                          label: 'Generic Name',
                          value: _medication!.genericName!,
                        ),
                      if (_medication!.brandName != null)
                        _DetailRow(
                          icon: Icons.label,
                          label: 'Brand Name',
                          value: _medication!.brandName!,
                        ),
                      if (_medication!.strength != null)
                        _DetailRow(
                          icon: Icons.scale,
                          label: 'Strength',
                          value: _medication!.strength!,
                        ),
                      if (_medication!.form != null)
                        _DetailRow(
                          icon: Icons.medication_liquid,
                          label: 'Form',
                          value: _medication!.form!,
                        ),
                      if (_medication!.dispensingUnit != null)
                        _DetailRow(
                          icon: Icons.straighten,
                          label: 'Dispensing Unit',
                          value: _medication!.dispensingUnit!,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Batch/Lot Number
            if (item.batchLotNumber != null) ...[
              _DetailCard(
                icon: Icons.inventory_2,
                label: 'Batch/Lot Number',
                value: item.batchLotNumber!,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            // Expiration Date
            if (item.expirationDate != null) ...[
              _DetailCard(
                icon: Icons.calendar_today,
                label: 'Expiration Date',
                value: dateFormat.format(item.expirationDate!),
                color: isExpired ? Colors.red : Colors.orange,
              ),
              const SizedBox(height: 12),
            ],

            // Date Received
            if (item.dateReceived != null) ...[
              _DetailCard(
                icon: Icons.event,
                label: 'Date Received',
                value: dateFormat.format(item.dateReceived!),
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            // Storage Location
            if (item.storageLocation != null) ...[
              _DetailCard(
                icon: Icons.location_on,
                label: 'Storage Location',
                value: item.storageLocation!,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            // Unit Cost
            if (item.unitCost != null) ...[
              _DetailCard(
                icon: Icons.attach_money,
                label: 'Unit Cost',
                value: '\$${item.unitCost!.toStringAsFixed(2)}',
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            // Reorder Point
            if (item.reorderPoint != null) ...[
              _DetailCard(
                icon: Icons.warning,
                label: 'Reorder Point',
                value: '${item.reorderPoint!}${_medication?.dispensingUnit != null ? ' ${_medication!.dispensingUnit}' : ''}',
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            // Created At
            _DetailCard(
              icon: Icons.access_time,
              label: 'Created',
              value: DateFormat('MMM dd, yyyy • hh:mm a').format(item.createdAt),
              color: colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _DetailCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: colorScheme.onSurface.withValues(alpha: 0.6),
          ),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

