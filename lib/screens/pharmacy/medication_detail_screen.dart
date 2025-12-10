import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flmhaiti_fall25team/models/medication.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/edit_medication_limited_screen.dart';

class MedicationDetailScreen extends StatelessWidget {
  final Medication medication;

  const MedicationDetailScreen({
    super.key,
    required this.medication,
  });

  String _formatEnumValue(String value) {
    return value.split('_').map((word) {
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dateFormat = DateFormat('MMM dd, yyyy');

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Medication Details'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditMedicationLimitedScreen(medication: medication),
                ),
              );
              if (result == true) {
                Navigator.pop(context, true); // Return to list and refresh
              }
            },
            tooltip: 'Edit',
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
                            Icons.medication,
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
                                medication.genericName ?? 'Unknown Medication',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (medication.brandName != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  medication.brandName!,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: colorScheme.onSurface.withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: (medication.active ?? true)
                                          ? Colors.green.withValues(alpha: 0.15)
                                          : Colors.grey.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      (medication.active ?? true) ? 'Active' : 'Inactive',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: (medication.active ?? true) ? Colors.green : Colors.grey,
                                      ),
                                    ),
                                  ),
                                  if (medication.isLowStock)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.red.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Low Stock',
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

            // Basic Information
            Text(
              'Basic Information',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            if (medication.strength != null) ...[
              _DetailCard(
                icon: Icons.scale,
                label: 'Strength',
                value: medication.strength!,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            if (medication.form != null) ...[
              _DetailCard(
                icon: Icons.medication_liquid,
                label: 'Form',
                value: _formatEnumValue(medication.form!),
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            if (medication.route != null) ...[
              _DetailCard(
                icon: Icons.route,
                label: 'Route',
                value: _formatEnumValue(medication.route!),
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            if (medication.dispensingUnit != null) ...[
              _DetailCard(
                icon: Icons.straighten,
                label: 'Dispensing Unit',
                value: _formatEnumValue(medication.dispensingUnit!),
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            if (medication.therapeuticClass != null) ...[
              _DetailCard(
                icon: Icons.category,
                label: 'Therapeutic Class',
                value: _formatEnumValue(medication.therapeuticClass!),
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            if (medication.manufacturer != null) ...[
              _DetailCard(
                icon: Icons.business,
                label: 'Manufacturer',
                value: medication.manufacturer!,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            // Inventory Information
            Text(
              'Inventory Information',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            _DetailCard(
              icon: Icons.inventory_2,
              label: 'Total Inventory Quantity',
              value: '${medication.totalInventoryQuantity}${medication.dispensingUnit != null ? ' ${_formatEnumValue(medication.dispensingUnit!)}' : ''}',
              color: colorScheme.primary,
            ),
            const SizedBox(height: 12),

            if (medication.minQuantity != null) ...[
              _DetailCard(
                icon: Icons.warning,
                label: 'Minimum Quantity',
                value: '${medication.minQuantity!}${medication.dispensingUnit != null ? ' ${_formatEnumValue(medication.dispensingUnit!)}' : ''}',
                color: medication.isLowStock ? Colors.red : colorScheme.primary,
              ),
              const SizedBox(height: 12),
            ],

            // Storage Requirements
            if (medication.requiresRefrig == true) ...[
              Text(
                'Storage Requirements',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _DetailCard(
                icon: Icons.ac_unit,
                label: 'Refrigeration',
                value: 'Required',
                color: Colors.blue,
              ),
              const SizedBox(height: 12),
            ],

            // Editable Fields Section
            Text(
              'Editable Information',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            _DetailCard(
              icon: Icons.toggle_on,
              label: 'Active Status',
              value: (medication.active ?? true) ? 'Active' : 'Inactive',
              color: (medication.active ?? true) ? Colors.green : Colors.grey,
            ),
            const SizedBox(height: 12),

            if (medication.notes != null && medication.notes!.isNotEmpty) ...[
              Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.note,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Notes',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        medication.notes!,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Metadata
            Text(
              'Metadata',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            _DetailCard(
              icon: Icons.access_time,
              label: 'Created',
              value: dateFormat.format(medication.createdAt),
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

