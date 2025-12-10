import 'package:flutter/material.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/medications_list_screen.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/inventory_list_screen.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/dispense_medication_screen.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/dispensations_list_screen.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/low_stock_medications_screen.dart';
import 'package:flmhaiti_fall25team/screens/pharmacy/expiring_medications_screen.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';
import 'package:flmhaiti_fall25team/services/inventory_service.dart';
import 'package:flmhaiti_fall25team/services/prescription_service.dart';

class PharmacyScreen extends StatefulWidget {
  const PharmacyScreen({super.key});

  @override
  State<PharmacyScreen> createState() => _PharmacyScreenState();
}

class _PharmacyScreenState extends State<PharmacyScreen> {
  final _medicationService = MedicationService();
  final _inventoryService = InventoryService();
  final _prescriptionService = PrescriptionService();

  int _medicationsCount = 0;
  int _expiringItemsCount = 0;
  int _inventoryItemsAtReorderCount = 0;
  int _lowStockItemsCount = 0;
  int _pendingPrescriptionsCount = 0;
  bool _isLoadingMetrics = true;

  @override
  void initState() {
    super.initState();
    _loadMetrics();
  }

  Future<void> _loadMetrics() async {
    setState(() => _isLoadingMetrics = true);
    try {
      // Load all metrics in parallel
      final results = await Future.wait([
        _medicationService.getAllMedications(),
        _inventoryService.getExpiringOrExpiredItems(),
        _inventoryService.getLowStockItems(),
        _medicationService.getMedicationsNeedingReorder(),
        _prescriptionService.getActivePrescriptions(),
      ]);

      setState(() {
        _medicationsCount = (results[0] as List).length;
        _expiringItemsCount = (results[1] as List).length;
        _inventoryItemsAtReorderCount = (results[2] as List).length;
        _lowStockItemsCount = (results[3] as List).length;
        _pendingPrescriptionsCount = (results[4] as List).length;
        _isLoadingMetrics = false;
      });
    } catch (e) {
      setState(() => _isLoadingMetrics = false);
      // Silently fail - metrics are not critical
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Pharmacy'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMetrics,
            tooltip: 'Refresh metrics',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadMetrics,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pharmacy Management',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Manage medications and inventory',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 24),

              // Dashboard Metrics
              _PharmacyDashboard(
                medicationsCount: _medicationsCount,
                expiringItemsCount: _expiringItemsCount,
                inventoryItemsAtReorderCount: _inventoryItemsAtReorderCount,
                lowStockItemsCount: _lowStockItemsCount,
                pendingPrescriptionsCount: _pendingPrescriptionsCount,
                isLoading: _isLoadingMetrics,
                onExpiringTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ExpiringMedicationsScreen(),
                  ),
                ),
                onInventoryReorderTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const InventoryListScreen(),
                  ),
                ),
                onLowStockTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LowStockMedicationsScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.1,
              ),
              children: [
                _PharmacyCard(
                  title: 'Medications',
                  subtitle: 'Add & manage medications',
                  icon: Icons.medication_outlined,
                  color: colorScheme.primary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MedicationsListScreen(),
                    ),
                  ),
                ),
                _PharmacyCard(
                  title: 'Inventory',
                  subtitle: 'Receive & track stock',
                  icon: Icons.inventory_2_outlined,
                  color: colorScheme.secondary,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const InventoryListScreen(),
                    ),
                  ),
                ),
                _PharmacyCard(
                  title: 'Dispense',
                  subtitle: 'Dispense medications to patients',
                  icon: Icons.medication_liquid,
                  color: const Color(0xFF43A047),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DispenseMedicationScreen(),
                    ),
                  ),
                ),
                _PharmacyCard(
                  title: 'Dispensations',
                  subtitle: 'View dispensation history',
                  icon: Icons.history,
                  color: const Color(0xFF5C6BC0),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DispensationsListScreen(),
                    ),
                  ),
                ),
                _PharmacyCard(
                  title: 'Low Stock',
                  subtitle: 'Medications needing reorder',
                  icon: Icons.warning,
                  color: Colors.red,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LowStockMedicationsScreen(),
                    ),
                  ),
                ),
                _PharmacyCard(
                  title: 'Expiring',
                  subtitle: 'Medications expiring soon',
                  icon: Icons.event_busy,
                  color: Colors.orange,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ExpiringMedicationsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _PharmacyCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _PharmacyCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.1),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PharmacyDashboard extends StatelessWidget {
  final int medicationsCount;
  final int expiringItemsCount;
  final int inventoryItemsAtReorderCount;
  final int lowStockItemsCount;
  final int pendingPrescriptionsCount;
  final bool isLoading;
  final VoidCallback onExpiringTap;
  final VoidCallback onInventoryReorderTap;
  final VoidCallback onLowStockTap;

  const _PharmacyDashboard({
    required this.medicationsCount,
    required this.expiringItemsCount,
    required this.inventoryItemsAtReorderCount,
    required this.lowStockItemsCount,
    required this.pendingPrescriptionsCount,
    required this.isLoading,
    required this.onExpiringTap,
    required this.onInventoryReorderTap,
    required this.onLowStockTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (isLoading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Overview',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    icon: Icons.medication,
                    label: 'Medications',
                    value: medicationsCount.toString(),
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.event_busy,
                    label: 'Expiring Soon',
                    value: expiringItemsCount.toString(),
                    color: Colors.orange,
                    isClickable: expiringItemsCount > 0,
                    onTap: expiringItemsCount > 0 ? onExpiringTap : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.inventory_2,
                    label: 'Items at Reorder',
                    value: inventoryItemsAtReorderCount.toString(),
                    color: Colors.amber,
                    isClickable: inventoryItemsAtReorderCount > 0,
                    onTap: inventoryItemsAtReorderCount > 0 ? onInventoryReorderTap : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.warning,
                    label: 'Low Stock',
                    value: lowStockItemsCount.toString(),
                    color: Colors.red,
                    isClickable: lowStockItemsCount > 0,
                    onTap: lowStockItemsCount > 0 ? onLowStockTap : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.pending_actions,
                    label: 'Pending Rx',
                    value: pendingPrescriptionsCount.toString(),
                    color: const Color(0xFF5C6BC0),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isClickable;
  final VoidCallback? onTap;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.isClickable = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Widget content = Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isClickable ? color.withValues(alpha: 0.3) : Colors.grey.shade200,
          width: isClickable ? 2 : 1,
        ),
        boxShadow: isClickable
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    if (isClickable && onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: content,
      );
    }

    return content;
  }
}
