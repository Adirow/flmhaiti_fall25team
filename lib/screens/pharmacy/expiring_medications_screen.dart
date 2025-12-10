import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flmhaiti_fall25team/models/inventory_item.dart';
import 'package:flmhaiti_fall25team/services/inventory_service.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/add_inventory_item_screen.dart';

class ExpiringMedicationsScreen extends StatefulWidget {
  const ExpiringMedicationsScreen({super.key});

  @override
  State<ExpiringMedicationsScreen> createState() => _ExpiringMedicationsScreenState();
}

class _ExpiringMedicationsScreenState extends State<ExpiringMedicationsScreen> {
  final InventoryService _inventoryService = InventoryService();
  final _searchController = TextEditingController();
  List<InventoryItem> _expiringItems = [];
  List<InventoryItem> _filteredItems = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadExpiringItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadExpiringItems() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final items = await _inventoryService.getExpiringOrExpiredItems();
      setState(() {
        _expiringItems = items;
        _filteredItems = items;
        _isLoading = false;
      });
      _filterItems(_searchQuery);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _filterItems(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredItems = _expiringItems;
      } else {
        _filteredItems = _expiringItems.where((item) {
          final medicationName = item.medicationName?.toLowerCase() ?? '';
          final batchLot = item.batchLotNumber?.toLowerCase() ?? '';
          final searchLower = query.toLowerCase();
          return medicationName.contains(searchLower) || batchLot.contains(searchLower);
        }).toList();
      }
    });
  }

  bool _isExpired(DateTime? expirationDate) {
    if (expirationDate == null) return false;
    return DateTime.now().isAfter(expirationDate);
  }

  int _daysUntilExpiration(DateTime? expirationDate) {
    if (expirationDate == null) return 999;
    final now = DateTime.now();
    final difference = expirationDate.difference(now);
    return difference.inDays;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Expiring Medications'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadExpiringItems,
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
              onChanged: _filterItems,
            ),
          ),
          Expanded(
            child: _buildItemsList(theme, colorScheme),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList(ThemeData theme, ColorScheme colorScheme) {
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
              'Error loading expiring items',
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
              onPressed: _loadExpiringItems,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_filteredItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_available,
              size: 64,
              color: Colors.green,
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isEmpty
                  ? 'No medications expiring soon'
                  : 'No medications match your search',
              style: theme.textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isEmpty
                  ? 'All medications have valid expiration dates'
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
      onRefresh: _loadExpiringItems,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filteredItems.length,
        itemBuilder: (context, index) {
          final item = _filteredItems[index];
          final isExpired = _isExpired(item.expirationDate);
          final daysUntil = _daysUntilExpiration(item.expirationDate);
          final statusColor = isExpired ? Colors.red : Colors.orange;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: statusColor.withValues(alpha: 0.3),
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
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isExpired ? Icons.event_busy : Icons.warning,
                  color: statusColor,
                  size: 24,
                ),
              ),
              title: Text(
                item.medicationName ?? 'Unknown Medication',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  if (item.batchLotNumber != null)
                    Text(
                      'Batch: ${item.batchLotNumber}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.inventory_2,
                        size: 16,
                        color: colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Quantity: ${item.quantityOnHand}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (item.expirationDate != null) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: statusColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Expires: ${DateFormat('MMM dd, yyyy').format(item.expirationDate!)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isExpired
                            ? 'EXPIRED ${daysUntil.abs()} days ago'
                            : 'Expires in $daysUntil days',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                  if (item.storageLocation != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Location: ${item.storageLocation}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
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
                    builder: (_) => AddInventoryItemScreen(inventoryItem: item),
                  ),
                );
                if (result == true) {
                  _loadExpiringItems();
                }
              },
            ),
          );
        },
      ),
    );
  }
}

