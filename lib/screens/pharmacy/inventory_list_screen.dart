import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flmhaiti_fall25team/models/inventory_item.dart';
import 'package:flmhaiti_fall25team/services/inventory_service.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/add_inventory_item_screen.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/inventory_item_detail_screen.dart';

class InventoryListScreen extends StatefulWidget {
  const InventoryListScreen({super.key});

  @override
  State<InventoryListScreen> createState() => _InventoryListScreenState();
}

class _InventoryListScreenState extends State<InventoryListScreen> {
  final InventoryService _inventoryService = InventoryService();
  final _searchController = TextEditingController();
  List<InventoryItem> _inventoryItems = [];
  List<InventoryItem> _filteredInventoryItems = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  InventoryStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    _loadInventoryItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInventoryItems() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final items = await _inventoryService.getAllInventoryItems();
      setState(() {
        _inventoryItems = items;
        _filteredInventoryItems = items;
        _isLoading = false;
      });
      _filterInventoryItems();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _filterInventoryItems() {
    setState(() {
      var filtered = _inventoryItems;

      // Apply status filter
      if (_statusFilter != null) {
        filtered = filtered.where((item) => item.status == _statusFilter).toList();
      }

      // Apply search query
      if (_searchQuery.isNotEmpty) {
        filtered = filtered.where((item) {
          final medicationName = item.medicationName?.toLowerCase() ?? '';
          final batchLot = item.batchLotNumber?.toLowerCase() ?? '';
          final storageLocation = item.storageLocation?.toLowerCase() ?? '';
          final searchLower = _searchQuery.toLowerCase();
          return medicationName.contains(searchLower) ||
              batchLot.contains(searchLower) ||
              storageLocation.contains(searchLower);
        }).toList();
      }

      _filteredInventoryItems = filtered;
    });
  }

  void _filterPrescriptions(String query) {
    setState(() {
      _searchQuery = query;
    });
    _filterInventoryItems();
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

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Inventory'),
        elevation: 0,
        actions: [
          PopupMenuButton<InventoryStatus?>(
            icon: const Icon(Icons.filter_list),
            onSelected: (status) {
              setState(() {
                _statusFilter = status;
              });
              _filterInventoryItems();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: null,
                child: Text('All'),
              ),
              ...InventoryStatus.values.map((status) => PopupMenuItem(
                value: status,
                child: Text(_getStatusLabel(status)),
              )),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadInventoryItems,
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
                hintText: 'Search inventory...',
                prefixIcon: Icon(Icons.search, color: colorScheme.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: _filterPrescriptions,
            ),
          ),
          Expanded(
            child: _buildInventoryList(theme, colorScheme),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddInventoryItemScreen(),
            ),
          );
          if (result == true) {
            _loadInventoryItems();
          }
        },
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        icon: const Icon(Icons.add),
        label: const Text('Receive Inventory'),
      ),
    );
  }

  Widget _buildInventoryList(ThemeData theme, ColorScheme colorScheme) {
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
              'Error loading inventory',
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
              onPressed: _loadInventoryItems,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_filteredInventoryItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isEmpty
                  ? 'No inventory items found'
                  : 'No inventory items match your search',
              style: theme.textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isEmpty
                  ? 'Receive inventory to get started'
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
      onRefresh: _loadInventoryItems,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filteredInventoryItems.length,
        itemBuilder: (context, index) {
          final item = _filteredInventoryItems[index];
          final statusColor = _getStatusColor(item.status, colorScheme);
          final isLowStock = item.isLowStock;
          final isExpired = item.isExpired;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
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
                  color: colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.inventory_2,
                  color: colorScheme.primary,
                  size: 24,
                ),
              ),
              title: Text(
                '${item.medicationName ?? 'Unknown Medication'}${item.medicationBrandName != null && item.medicationBrandName != item.medicationName ? ' (${item.medicationBrandName})' : ''}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        'Qty: ${item.quantityOnHand}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: isLowStock ? Colors.orange : colorScheme.onSurface,
                        ),
                      ),
                      if (item.batchLotNumber != null) ...[
                        const SizedBox(width: 12),
                        Text(
                          'Batch: ${item.batchLotNumber}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (item.expirationDate != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Expires: ${DateFormat('MMM dd, yyyy').format(item.expirationDate!)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isExpired ? Colors.red : Colors.orange,
                        fontWeight: isExpired ? FontWeight.w600 : FontWeight.normal,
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
                  if (item.unitCost != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Cost: \$${item.unitCost!.toStringAsFixed(2)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _getStatusLabel(item.status),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ),
                      if (isLowStock)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Low Stock',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange,
                            ),
                          ),
                        ),
                      if (isExpired)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Expired',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                            ),
                          ),
                        ),
                    ],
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
                    builder: (_) => InventoryItemDetailScreen(inventoryItem: item),
                  ),
                );
                if (result == true) {
                  _loadInventoryItems();
                }
              },
            ),
          );
        },
      ),
    );
  }
}

