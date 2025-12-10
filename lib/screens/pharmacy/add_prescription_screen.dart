import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flmhaiti_fall25team/models/prescription.dart';
import 'package:flmhaiti_fall25team/models/medication.dart';
import 'package:flmhaiti_fall25team/services/prescription_service.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';
import 'package:flmhaiti_fall25team/services/patient_service.dart';
import 'package:flmhaiti_fall25team/models/patient.dart';

class AddPrescriptionScreen extends StatefulWidget {
  final Prescription? prescription; // If provided, we're editing

  const AddPrescriptionScreen({super.key, this.prescription});

  @override
  State<AddPrescriptionScreen> createState() => _AddPrescriptionScreenState();
}

class _AddPrescriptionScreenState extends State<AddPrescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _prescriptionService = PrescriptionService();
  final _medicationService = MedicationService();
  final _patientService = PatientService();
  bool _isLoading = false;
  bool _isLoadingData = true;

  // Controllers
  final _patientSearchController = TextEditingController();
  final _medicationSearchController = TextEditingController();
  final _dosageController = TextEditingController();
  final _frequencyController = TextEditingController();
  final _durationController = TextEditingController();
  final _quantityPrescribedController = TextEditingController();
  final _diagnosisIndicationController = TextEditingController();
  final _specialInstructionsController = TextEditingController();

  // Selection
  Patient? _selectedPatient;
  Medication? _selectedMedication;
  List<Patient> _patients = [];
  List<Patient> _filteredPatients = [];
  List<Medication> _medications = [];
  List<Medication> _filteredMedications = [];

  // Other fields
  PrescriptionStatus _status = PrescriptionStatus.pending;
  DateTime? _dateExpires;

  @override
  void initState() {
    super.initState();
    _loadData();
    if (widget.prescription != null) {
      _populateForm(widget.prescription!);
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoadingData = true);
    try {
      final patients = await _patientService.getAllPatients();
      final medications = await _medicationService.getActiveMedications();
      
      // If editing, load the patient and medication
      if (widget.prescription != null) {
        try {
          final patient = await _patientService.getPatientById(widget.prescription!.patientId);
          final medication = await _medicationService.getMedicationById(widget.prescription!.medicationId);
          setState(() {
            _selectedPatient = patient;
            _selectedMedication = medication;
          });
        } catch (e) {
          // Ignore errors loading patient/medication
        }
      }
      
      setState(() {
        _patients = patients;
        _filteredPatients = patients;
        _medications = medications;
        _filteredMedications = medications;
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

  void _filterMedications(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredMedications = _medications;
      } else {
        _filteredMedications = _medications.where((medication) {
          final genericName = medication.genericName?.toLowerCase() ?? '';
          final brandName = medication.brandName?.toLowerCase() ?? '';
          final searchLower = query.toLowerCase();
          return genericName.contains(searchLower) || brandName.contains(searchLower);
        }).toList();
      }
    });
  }

  void _populateForm(Prescription prescription) {
    // Patient and medication are loaded asynchronously in initState
    _dosageController.text = prescription.dosage?.toString() ?? '';
    _frequencyController.text = prescription.frequency ?? '';
    _durationController.text = prescription.duration ?? '';
    _quantityPrescribedController.text = prescription.quantityPrescribed?.toString() ?? '';
    _diagnosisIndicationController.text = prescription.diagnosisIndication ?? '';
    _specialInstructionsController.text = prescription.specialInstructions ?? '';
    _status = prescription.status;
    _dateExpires = prescription.dateExpires;
  }

  @override
  void dispose() {
    _patientSearchController.dispose();
    _medicationSearchController.dispose();
    _dosageController.dispose();
    _frequencyController.dispose();
    _durationController.dispose();
    _quantityPrescribedController.dispose();
    _diagnosisIndicationController.dispose();
    _specialInstructionsController.dispose();
    super.dispose();
  }

  Future<void> _savePrescription() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedPatient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a patient')),
      );
      return;
    }

    if (_selectedMedication == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a medication')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prescriptionData = {
        'patient_id': _selectedPatient!.id,
        'medication_id': _selectedMedication!.id,
        'dosage': _dosageController.text.trim().isEmpty
            ? null
            : double.tryParse(_dosageController.text.trim()),
        'frequency': _frequencyController.text.trim().isEmpty
            ? null
            : _frequencyController.text.trim(),
        'duration': _durationController.text.trim().isEmpty
            ? null
            : _durationController.text.trim(),
        'quantity_prescribed': _quantityPrescribedController.text.trim().isEmpty
            ? null
            : double.tryParse(_quantityPrescribedController.text.trim()),
        'diagnosis_indication': _diagnosisIndicationController.text.trim().isEmpty
            ? null
            : _diagnosisIndicationController.text.trim(),
        'date_expires': _dateExpires?.toIso8601String(),
        'special_instructions': _specialInstructionsController.text.trim().isEmpty
            ? null
            : _specialInstructionsController.text.trim(),
        // Status is always 'pending' for new prescriptions
        'status': widget.prescription != null ? _status : PrescriptionStatus.pending,
      };

      if (widget.prescription != null) {
        await _prescriptionService.updatePrescription(
          widget.prescription!.id,
          prescriptionData,
        );
      } else {
        // For new prescriptions, set quantity_dispensed to 0 (required by DB NOT NULL constraint)
        prescriptionData['quantity_dispensed'] = 0;
        await _prescriptionService.createPrescription(prescriptionData);
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.prescription != null
                  ? 'Prescription updated successfully'
                  : 'Prescription created successfully',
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

  String _getStatusLabel(PrescriptionStatus status) {
    switch (status) {
      case PrescriptionStatus.pending:
        return 'Pending';
      case PrescriptionStatus.partiallyFilled:
        return 'Partially Filled';
      case PrescriptionStatus.completed:
        return 'Completed';
      case PrescriptionStatus.cancelled:
        return 'Cancelled';
      case PrescriptionStatus.expired:
        return 'Expired';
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
          title: Text(widget.prescription != null ? 'Edit Prescription' : 'New Prescription'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(widget.prescription != null ? 'Edit Prescription' : 'New Prescription'),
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
                widget.prescription != null
                    ? 'Edit Prescription'
                    : 'Create New Prescription',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.prescription != null
                    ? 'Update prescription details. Status and dispensing information are managed separately.'
                    : 'Create a prescription order. Medication will be dispensed separately through the pharmacy.',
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
              if (widget.prescription != null || _selectedPatient != null)
                // Show selected patient (edit mode or already selected)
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
                              _selectedPatient?.name ?? 'Loading...',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text('ID: ${_selectedPatient?.numericId ?? "N/A"}'),
                          ],
                        ),
                      ),
                      if (widget.prescription == null)
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            setState(() {
                              _selectedPatient = null;
                              _selectedMedication = null;
                            });
                          },
                        ),
                    ],
                  ),
                )
              else
                // Patient search
                Column(
                  children: [
                    TextField(
                      controller: _patientSearchController,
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
                                  onTap: () {
                                    setState(() {
                                      _selectedPatient = patient;
                                      _patientSearchController.clear();
                                      _filteredPatients = _patients;
                                    });
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),

              if (_selectedPatient != null) ...[
                const SizedBox(height: 32),
                // Step 2: Medication Selection
                Text(
                  'Step 2: Select Medication',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                if (_selectedMedication != null)
                  // Show selected medication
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
                        Icon(Icons.medication, color: colorScheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_selectedMedication!.genericName ?? _selectedMedication!.brandName ?? 'Unknown'}${_selectedMedication!.strength != null ? ' (${_selectedMedication!.strength})' : ''}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (_selectedMedication!.brandName != null &&
                                  _selectedMedication!.brandName !=
                                      _selectedMedication!.genericName)
                                Text('Brand: ${_selectedMedication!.brandName}'),
                            ],
                          ),
                        ),
                        if (widget.prescription == null)
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              setState(() {
                                _selectedMedication = null;
                              });
                            },
                          ),
                      ],
                    ),
                  )
                else
                  // Medication search
                  Column(
                    children: [
                      TextField(
                        controller: _medicationSearchController,
                        decoration: InputDecoration(
                          hintText: 'Search medications...',
                          prefixIcon: Icon(Icons.search, color: colorScheme.primary),
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        onChanged: _filterMedications,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 200),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: _filteredMedications.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('No medications found'),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                itemCount: _filteredMedications.length,
                                itemBuilder: (context, index) {
                                  final medication = _filteredMedications[index];
                                  return ListTile(
                                    title: Text(
                                      '${medication.genericName ?? medication.brandName ?? 'Unknown'}${medication.strength != null ? ' (${medication.strength})' : ''}',
                                    ),
                                    subtitle: medication.brandName != null &&
                                            medication.brandName != medication.genericName
                                        ? Text('Brand: ${medication.brandName}')
                                        : null,
                                    onTap: () {
                  setState(() {
                                        _selectedMedication = medication;
                                        _medicationSearchController.clear();
                                        _filteredMedications = _medications;
                  });
                },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
              ],

              if ((widget.prescription != null) ||
                  (_selectedPatient != null && _selectedMedication != null)) ...[
                if (_selectedPatient != null && _selectedMedication != null) ...[
                  const SizedBox(height: 32),
                  // Step 3: Prescription Details
                  Text(
                    'Step 3: Prescription Details',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
                ],

              // Dosage
              TextFormField(
                controller: _dosageController,
                decoration: const InputDecoration(
                  labelText: 'Dosage',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.science),
                  hintText: 'e.g., 500',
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

              // Frequency
              TextFormField(
                controller: _frequencyController,
                decoration: const InputDecoration(
                  labelText: 'Frequency',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.schedule),
                  hintText: 'e.g., 2x daily',
                ),
              ),
              const SizedBox(height: 16),

              // Duration
              TextFormField(
                controller: _durationController,
                decoration: const InputDecoration(
                  labelText: 'Duration',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                  hintText: 'e.g., 7 days',
                ),
              ),
              const SizedBox(height: 16),

              // Quantity Prescribed
              TextFormField(
                controller: _quantityPrescribedController,
                decoration: const InputDecoration(
                  labelText: 'Quantity Prescribed',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.numbers),
                  hintText: 'e.g., 14',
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

              // Diagnosis/Indication
              TextFormField(
                controller: _diagnosisIndicationController,
                decoration: const InputDecoration(
                  labelText: 'Diagnosis/Indication',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.medical_services),
                  hintText: 'Reason for prescription',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),

              // Date Expires
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _dateExpires ?? DateTime.now().add(const Duration(days: 30)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    setState(() {
                      _dateExpires = date;
                    });
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Expiry Date',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.event_busy),
                  ),
                  child: Text(
                    _dateExpires != null
                        ? DateFormat('MMM dd, yyyy').format(_dateExpires!)
                        : 'Select expiry date (optional)',
                    style: TextStyle(
                      color: _dateExpires != null
                          ? colorScheme.onSurface
                          : colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Special Instructions
              TextFormField(
                controller: _specialInstructionsController,
                decoration: const InputDecoration(
                  labelText: 'Special Instructions',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                  hintText: 'Special instructions for patient',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Status (read-only when editing, hidden when creating)
              if (widget.prescription != null) ...[
              TextFormField(
                  initialValue: _getStatusLabel(_status),
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.info),
                    helperText: 'Status is updated automatically when medication is dispensed',
                  ),
                  enabled: false,
                ),
                const SizedBox(height: 16),
              ] else ...[
                // Show info that status will be pending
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
                          'This prescription will be created with "Pending" status. Status and quantity dispensed will be updated when medication is dispensed.',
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
                  onPressed: _isLoading ? null : _savePrescription,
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
                          widget.prescription != null
                              ? 'Update Prescription'
                              : 'Create Prescription',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}