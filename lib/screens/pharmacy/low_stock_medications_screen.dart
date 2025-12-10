import 'package:flutter/material.dart';
import 'package:flmhaiti_fall25team/models/medication.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/add_medication_screen.dart';

class LowStockMedicationsScreen extends StatefulWidget {
  const LowStockMedicationsScreen({super.key});

  @override
  State<LowStockMedicationsScreen> createState() => _LowStockMedicationsScreenState();
}

class _LowStockMedicationsScreenState extends State<LowStockMedicationsScreen> {
  final MedicationService _medicationService = MedicationService();
  final _searchController = TextEditingController();
  List<Medication> _lowStockMedications = [];
  List<Medication> _filteredMedications = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadLowStockMedications();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLowStockMedications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final medications = await _medicationService.getMedicationsNeedingReorder();
      setState(() {
        _lowStockMedications = medications;
        _filteredMedications = medications;
        _isLoading = false;
      });
      _filterMedications(_searchQuery);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _filterMedications(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredMedications = _lowStockMedications;
      } else {
        _filteredMedications = _lowStockMedications.where((medication) {
          final genericName = medication.genericName?.toLowerCase() ?? '';
          final brandName = medication.brandName?.toLowerCase() ?? '';
          final searchLower = query.toLowerCase();
          return genericName.contains(searchLower) || brandName.contains(searchLower);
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
        title: const Text('Low Stock Medications'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadLowStockMedications,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search medications...',
                prefixIcon: Icon(Icons.search, color: colorScheme.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: _filterMedications,
            ),
          ),
          Expanded(
            child: _buildMedicationsList(theme, colorScheme),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicationsList(ThemeData theme, ColorScheme colorScheme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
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
              'Error loading medications',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadLowStockMedications,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_filteredMedications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Colors.green,
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isEmpty
                  ? 'No medications need reorder'
                  : 'No medications match your search',
              style: theme.textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isEmpty
                  ? 'All medications have sufficient stock'
                  : 'Try a different search term',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadLowStockMedications,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filteredMedications.length,
        itemBuilder: (context, index) {
          final medication = _filteredMedications[index];
          final shortage = (medication.minQuantity ?? 0) - medication.totalInventoryQuantity;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.red.withValues(alpha: 0.3),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.warning,
                  color: Colors.red,
                  size: 24,
                ),
              ),
              title: Text(
                medication.genericName ?? '—',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  if (medication.brandName != null && medication.brandName!.isNotEmpty)
                    Text(
                      'Brand: ${medication.brandName}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.inventory_2,
                        size: 16,
                        color: Colors.red,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Current Stock: ${medication.totalInventoryQuantity}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.trending_down,
                        size: 16,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Minimum Required: ${medication.minQuantity ?? 0}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Shortage: $shortage',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
              trailing: Icon(
                Icons.chevron_right,
                color: colorScheme.onSurface.withValues(alpha: 0.3),
              ),
              onTap: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddMedicationScreen(medication: medication),
                  ),
                );
                if (result == true) {
                  _loadLowStockMedications();
                }
              },
            ),
          );
        },
      ),
    );
  }
}

