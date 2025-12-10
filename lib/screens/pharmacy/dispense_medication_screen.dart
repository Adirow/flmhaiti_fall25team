import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flmhaiti_fall25team/models/patient.dart';
import 'package:flmhaiti_fall25team/models/prescription.dart';
import 'package:flmhaiti_fall25team/models/inventory_item.dart';
import 'package:flmhaiti_fall25team/services/patient_service.dart';
import 'package:flmhaiti_fall25team/services/medication_dispense_service.dart';

class DispenseMedicationScreen extends StatefulWidget {
  const DispenseMedicationScreen({super.key});

  @override
  State<DispenseMedicationScreen> createState() => _DispenseMedicationScreenState();
}

class _DispenseMedicationScreenState extends State<DispenseMedicationScreen> {
  final _patientService = PatientService();
  final _dispenseService = MedicationDispenseService();
  final _searchController = TextEditingController();
  final _quantityController = TextEditingController();
  final _copayController = TextEditingController();
  final _instructionsController = TextEditingController();

  List<Patient> _patients = [];
  List<Patient> _filteredPatients = [];
  Patient? _selectedPatient;
  List<Prescription> _prescriptions = [];
  Prescription? _selectedPrescription;
  List<InventoryItem> _availableInventory = [];
  InventoryItem? _selectedInventoryItem;
  int _totalAvailableInventory = 0;
  bool _isLoading = false;
  bool _isLoadingData = false;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _quantityController.dispose();
    _copayController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _loadPatients() async {
    setState(() => _isLoadingData = true);
    try {
      final patients = await _patientService.getAllPatients();
      setState(() {
        _patients = patients;
        _filteredPatients = patients;
        _isLoadingData = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingData = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading patients: $e')),
        );
      }
    }
  }

  void _filterPatients(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredPatients = _patients;
      } else {
        _filteredPatients = _patients.where((patient) {
          final name = patient.name.toLowerCase();
          final numericId = patient.numericId.toString();
          final searchLower = query.toLowerCase();
          return name.contains(searchLower) || numericId.contains(searchLower);
        }).toList();
      }
    });
  }

  Future<void> _selectPatient(Patient patient) async {
    setState(() {
      _selectedPatient = patient;
      _prescriptions = [];
      _selectedPrescription = null;
      _availableInventory = [];
      _selectedInventoryItem = null;
      _totalAvailableInventory = 0;
      _quantityController.clear();
    });

    try {
      setState(() => _isLoadingData = true);
      final prescriptions = await _dispenseService.getDispensablePrescriptions(patient.id);
      setState(() {
        _prescriptions = prescriptions;
        _isLoadingData = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingData = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading prescriptions: $e')),
        );
      }
    }
  }

  Future<void> _selectPrescription(Prescription prescription) async {
    setState(() {
      _selectedPrescription = prescription;
      _availableInventory = [];
      _selectedInventoryItem = null;
      _totalAvailableInventory = 0;
      _quantityController.clear();
    });

    try {
      setState(() => _isLoadingData = true);
      final inventory = await _dispenseService.getAvailableInventoryForMedication(
        prescription.medicationId,
      );
      final total = await _dispenseService.getTotalAvailableInventory(
        prescription.medicationId,
      );
      setState(() {
        _availableInventory = inventory;
        _totalAvailableInventory = total;
        _isLoadingData = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingData = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading inventory: $e')),
        );
      }
    }
  }

  double _getRemainingQuantity() {
    if (_selectedPrescription == null) return 0;
    final prescribed = _selectedPrescription!.quantityPrescribed ?? 0;
    final dispensed = _selectedPrescription!.quantityDispensed ?? 0;
    return prescribed - dispensed;
  }

  Future<void> _dispenseMedication() async {
    if (_selectedPatient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a patient')),
      );
      return;
    }

    if (_selectedPrescription == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a prescription')),
      );
      return;
    }

    if (_selectedInventoryItem == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an inventory item')),
      );
      return;
    }

    final quantity = double.tryParse(_quantityController.text.trim());
    if (quantity == null || quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid quantity')),
      );
      return;
    }

    final remaining = _getRemainingQuantity();
    if (quantity > remaining) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cannot dispense more than remaining quantity: $remaining'),
        ),
      );
      return;
    }

    if (quantity > _selectedInventoryItem!.quantityOnHand) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Insufficient inventory. Available: ${_selectedInventoryItem!.quantityOnHand}',
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final copay = _copayController.text.trim().isEmpty
          ? null
          : double.tryParse(_copayController.text.trim());
      final instructions = _instructionsController.text.trim().isEmpty
          ? null
          : _instructionsController.text.trim();

      await _dispenseService.dispenseMedication(
        prescriptionId: _selectedPrescription!.id,
        inventoryItemId: _selectedInventoryItem!.id,
        quantityToDispense: quantity,
        copayAmount: copay,
        instructionsGiven: instructions,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Medication dispensed successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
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

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Dispense Medication'),
        elevation: 0,
      ),
      body: _isLoadingData
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dispense Medication',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Select patient, prescription, and inventory to dispense',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Step 1: Patient Selection
                  Text(
                    'Step 1: Select Patient',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search patients...',
                      prefixIcon: Icon(Icons.search, color: colorScheme.primary),
                      border: const OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    onChanged: _filterPatients,
                  ),
                  const SizedBox(height: 16),
                  if (_selectedPatient == null)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 200),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: _filteredPatients.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('No patients found'),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: _filteredPatients.length,
                              itemBuilder: (context, index) {
                                final patient = _filteredPatients[index];
                                return ListTile(
                                  title: Text(patient.name),
                                  subtitle: Text('ID: ${patient.numericId}'),
                                  onTap: () => _selectPatient(patient),
                                );
                              },
                            ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.person, color: colorScheme.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedPatient!.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text('ID: ${_selectedPatient!.numericId}'),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              setState(() {
                                _selectedPatient = null;
                                _prescriptions = [];
                                _selectedPrescription = null;
                                _availableInventory = [];
                                _selectedInventoryItem = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                  if (_selectedPatient != null) ...[
                    const SizedBox(height: 32),
                    // Step 2: Prescription Selection
                    Text(
                      'Step 2: Select Prescription',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_prescriptions.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.orange),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No dispensable prescriptions found for this patient',
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._prescriptions.map((prescription) {
                        final remaining = (prescription.quantityPrescribed ?? 0) -
                            (prescription.quantityDispensed ?? 0);
                        final isSelected = _selectedPrescription?.id == prescription.id;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colorScheme.primaryContainer.withValues(alpha: 0.3)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? colorScheme.primary
                                  : Colors.grey.shade300,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: ListTile(
                            title: Text(
                              prescription.medicationName ?? 'Unknown Medication',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Prescribed: ${prescription.quantityPrescribed ?? 0}'),
                                Text('Dispensed: ${prescription.quantityDispensed ?? 0}'),
                                Text(
                                  'Remaining: $remaining',
                                  style: TextStyle(
                                    color: remaining > 0 ? Colors.green : Colors.grey,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (prescription.dateExpires != null)
                                  Text(
                                    'Expires: ${DateFormat('MMM dd, yyyy').format(prescription.dateExpires!)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                              ],
                            ),
                            trailing: isSelected
                                ? Icon(Icons.check_circle, color: colorScheme.primary)
                                : const Icon(Icons.radio_button_unchecked),
                            onTap: () => _selectPrescription(prescription),
                          ),
                        );
                      }),
                  ],

                  if (_selectedPrescription != null) ...[
                    const SizedBox(height: 32),
                    // Step 3: Inventory Selection
                    Text(
                      'Step 3: Select Inventory & Quantity',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: colorScheme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Total Available: $_totalAvailableInventory\n'
                              'Remaining Needed: ${_getRemainingQuantity()}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_availableInventory.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.warning, color: Colors.red),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No available inventory for this medication',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._availableInventory.map((item) {
                        final isSelected = _selectedInventoryItem?.id == item.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colorScheme.primaryContainer.withValues(alpha: 0.3)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected
                                  ? colorScheme.primary
                                  : Colors.grey.shade300,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: ListTile(
                            title: Text(
                              'Batch: ${item.batchLotNumber ?? "N/A"}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Available: ${item.quantityOnHand}'),
                                if (item.expirationDate != null)
                                  Text(
                                    'Expires: ${DateFormat('MMM dd, yyyy').format(item.expirationDate!)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                if (item.storageLocation != null)
                                  Text('Location: ${item.storageLocation}'),
                              ],
                            ),
                            trailing: isSelected
                                ? Icon(Icons.check_circle, color: colorScheme.primary)
                                : const Icon(Icons.radio_button_unchecked),
                            onTap: () {
                              setState(() {
                                _selectedInventoryItem = item;
                                _quantityController.clear();
                              });
                            },
                          ),
                        );
                      }),

                    if (_selectedInventoryItem != null) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _quantityController,
                        decoration: InputDecoration(
                          labelText: 'Quantity to Dispense *',
                          hintText: 'Max: ${_selectedInventoryItem!.quantityOnHand}',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.numbers),
                          helperText:
                              'Remaining needed: ${_getRemainingQuantity()}\n'
                              'Available in selected batch: ${_selectedInventoryItem!.quantityOnHand}',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _copayController,
                        decoration: const InputDecoration(
                          labelText: 'Copay Amount (optional)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.attach_money),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _instructionsController,
                        decoration: const InputDecoration(
                          labelText: 'Instructions Given (optional)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.note),
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _dispenseMedication,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text(
                                  'Dispense Medication',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                      const SizedBox(height: 32), // Extra padding at bottom
                    ],
                  ],
                ],
              ),
            ),
    );
  }
}

