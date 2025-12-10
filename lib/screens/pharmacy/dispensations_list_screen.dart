import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flmhaiti_fall25team/models/medication_dispense.dart';
import 'package:flmhaiti_fall25team/services/medication_dispense_service.dart';

class DispensationsListScreen extends StatefulWidget {
  const DispensationsListScreen({super.key});

  @override
  State<DispensationsListScreen> createState() => _DispensationsListScreenState();
}

class _DispensationsListScreenState extends State<DispensationsListScreen> {
  final _dispenseService = MedicationDispenseService();
  final _searchController = TextEditingController();
  List<MedicationDispense> _allDispensations = [];
  List<MedicationDispense> _filteredDispensations = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDispensations();
    _searchController.addListener(_filterDispensations);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDispensations() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final dispensations = await _dispenseService.getAllDispenses();
      setState(() {
        _allDispensations = dispensations;
        _filteredDispensations = dispensations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _filterDispensations() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredDispensations = _allDispensations;
      } else {
        _filteredDispensations = _allDispensations.where((dispense) {
          final patientName = dispense.patientName?.toLowerCase() ?? '';
          final medicationName = dispense.medicationName?.toLowerCase() ?? '';
          final batchLot = dispense.inventoryItemBatchLot?.toLowerCase() ?? '';
          final dispenserName = dispense.dispensedByName?.toLowerCase() ?? '';
          return patientName.contains(query) ||
              medicationName.contains(query) ||
              batchLot.contains(query) ||
              dispenserName.contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Dispensation History'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by patient, medication, batch, or dispenser...',
                prefixIcon: Icon(Icons.search, color: colorScheme.primary),
                border: const OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),

          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 48,
                              color: colorScheme.error,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Error loading dispensations',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _error!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _loadDispensations,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _filteredDispensations.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.medication_liquid_outlined,
                                  size: 64,
                                  color: colorScheme.onSurface.withValues(alpha: 0.3),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchController.text.isEmpty
                                      ? 'No dispensations found'
                                      : 'No matching dispensations',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadDispensations,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: _filteredDispensations.length,
                              itemBuilder: (context, index) {
                                final dispense = _filteredDispensations[index];
                                return _DispensationCard(dispense: dispense);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _DispensationCard extends StatelessWidget {
  final MedicationDispense dispense;

  const _DispensationCard({required this.dispense});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dateFormat = DateFormat('MMM dd, yyyy');
    final timeFormat = DateFormat('hh:mm a');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.medication_liquid,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dispense.medicationName ?? 'Unknown Medication',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Patient: ${dispense.patientName ?? 'Unknown'}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Details
            _DetailRow(
              icon: Icons.scale,
              label: 'Quantity',
              value: '${dispense.quantityDispensed}',
            ),
            if (dispense.inventoryItemBatchLot != null)
              _DetailRow(
                icon: Icons.inventory_2,
                label: 'Batch/Lot',
                value: dispense.inventoryItemBatchLot!,
              ),
            _DetailRow(
              icon: Icons.calendar_today,
              label: 'Date',
              value: dateFormat.format(dispense.dateTimeDispensed),
            ),
            _DetailRow(
              icon: Icons.access_time,
              label: 'Time',
              value: timeFormat.format(dispense.dateTimeDispensed),
            ),
            if (dispense.dispensedByName != null)
              _DetailRow(
                icon: Icons.person,
                label: 'Dispensed by',
                value: dispense.dispensedByName!,
              ),
            if (dispense.copayAmount != null)
              _DetailRow(
                icon: Icons.attach_money,
                label: 'Copay',
                value: '\$${dispense.copayAmount!.toStringAsFixed(2)}',
              ),
            if (dispense.instructionsGiven != null && dispense.instructionsGiven!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.note,
                      size: 16,
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        dispense.instructionsGiven!,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

