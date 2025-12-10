import 'package:flutter/material.dart';
import 'package:flmhaiti_fall25team/models/medication.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';

class AddMedicationScreen extends StatefulWidget {
  final Medication? medication; // If provided, we're editing

  const AddMedicationScreen({super.key, this.medication});

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _medicationService = MedicationService();
  bool _isLoading = false;

  // Controllers
  final _genericNameController = TextEditingController();
  final _brandNameController = TextEditingController();
  final _strengthController = TextEditingController();
  final _manufacturerController = TextEditingController();
  final _notesController = TextEditingController();
  final _minQuantityController = TextEditingController();

  // Dropdown values
  String? _selectedForm;
  String? _selectedRoute;
  String? _selectedDispensingUnit;
  String? _selectedTherapeuticClass;

  // Boolean values
  bool _requiresRefrigeration = false;
  bool _active = true;

  // Enum options
  static const List<String> _medicationForms = [
    'tablet',
    'capsule',
    'caplet',
    'syrup',
    'suspension',
    'solution',
    'elixir',
    'injection',
    'ampoule',
    'vial',
    'cream',
    'ointment',
    'gel',
    'lotion',
    'paste',
    'foam',
    'spray',
    'inhaler',
    'aerosol',
    'patch',
    'suppository',
    'pessary',
    'drops',
    'powder',
    'granules',
  ];

  static const List<String> _medicationRoutes = [
    'oral',
    'sublingual',
    'buccal',
    'intravenous',
    'intramuscular',
    'subcutaneous',
    'topical',
    'transdermal',
    'rectal',
    'vaginal',
    'ophthalmic',
    'otic',
    'nasal',
    'inhalation',
    'intradermal',
  ];

  static const List<String> _dispensingUnits = [
    'tablets',
    'capsules',
    'caplets',
    'ml',
    'liters',
    'grams',
    'mg',
    'vials',
    'ampoules',
    'inhalers',
    'patches',
    'suppositories',
    'pessaries',
    'drops',
    'tubes',
    'bottles',
    'sachets',
    'units',
  ];

  static const List<String> _therapeuticClasses = [
    'analgesic',
    'antibiotic',
    'antifungal',
    'antiviral',
    'antiparasitic',
    'anti_inflammatory',
    'antipyretic',
    'antihypertensive',
    'antidiabetic',
    'anticoagulant',
    'antiplatelet',
    'antacid',
    'antiemetic',
    'antidiarrheal',
    'laxative',
    'antihistamine',
    'decongestant',
    'bronchodilator',
    'corticosteroid',
    'antidepressant',
    'antipsychotic',
    'anxiolytic',
    'sedative',
    'anticonvulsant',
    'muscle_relaxant',
    'vitamin',
    'mineral_supplement',
    'hormone',
    'contraceptive',
    'diuretic',
    'antiarrhythmic',
    'vasodilator',
    'other',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.medication != null) {
      _populateForm(widget.medication!);
    }
  }

  void _populateForm(Medication medication) {
    _genericNameController.text = medication.genericName ?? '';
    _brandNameController.text = medication.brandName ?? '';
    _strengthController.text = medication.strength ?? '';
    _manufacturerController.text = medication.manufacturer ?? '';
    _notesController.text = medication.notes ?? '';
    _minQuantityController.text = medication.minQuantity?.toString() ?? '';
    _selectedForm = medication.form;
    _selectedRoute = medication.route;
    _selectedDispensingUnit = medication.dispensingUnit;
    _selectedTherapeuticClass = medication.therapeuticClass;
    _requiresRefrigeration = medication.requiresRefrig ?? false;
    _active = medication.active ?? true;
  }

  @override
  void dispose() {
    _genericNameController.dispose();
    _brandNameController.dispose();
    _strengthController.dispose();
    _manufacturerController.dispose();
    _notesController.dispose();
    _minQuantityController.dispose();
    super.dispose();
  }

  String _formatEnumValue(String value) {
    return value.split('_').map((word) {
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  Future<void> _saveMedication() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Validate min_quantity
      final minQuantity = int.tryParse(_minQuantityController.text.trim());
      if (minQuantity == null || minQuantity < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid minimum quantity')),
        );
        setState(() => _isLoading = false);
        return;
      }

      final medicationData = {
        'generic_name': _genericNameController.text.trim().isEmpty
            ? null
            : _genericNameController.text.trim(),
        'brand_name': _brandNameController.text.trim().isEmpty
            ? null
            : _brandNameController.text.trim(),
        'form': _selectedForm,
        'strength': _strengthController.text.trim().isEmpty
            ? null
            : _strengthController.text.trim(),
        'route': _selectedRoute,
        'dispensing_unit': _selectedDispensingUnit,
        'therapeutic_class': _selectedTherapeuticClass,
        'requires_refrigeration': _requiresRefrigeration,
        'manufacturer': _manufacturerController.text.trim().isEmpty
            ? null
            : _manufacturerController.text.trim(),
        'active': _active,
        'notes': _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        'min_quantity': minQuantity,
      };

      if (widget.medication != null) {
        // Update existing medication (don't change total_inventory_quantity)
        await _medicationService.updateMedication(
          widget.medication!.id,
          medicationData,
        );
      } else {
        // Create new medication - set total_inventory_quantity to 0
        medicationData['total_inventory_quantity'] = 0;
        await _medicationService.createMedication(medicationData);
      }

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.medication != null
                  ? 'Medication updated successfully'
                  : 'Medication added successfully',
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(widget.medication != null ? 'Edit Medication' : 'Add Medication'),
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
                widget.medication != null
                    ? 'Edit Medication Details'
                    : 'Add New Medication',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Fill in the medication information below',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 32),

              // Generic Name (Required)
              TextFormField(
                controller: _genericNameController,
                decoration: const InputDecoration(
                  labelText: 'Generic Name *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.medication),
                  hintText: 'e.g., Paracetamol',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Generic name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Brand Name
              TextFormField(
                controller: _brandNameController,
                decoration: const InputDecoration(
                  labelText: 'Brand Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.label),
                  hintText: 'e.g., Tylenol',
                ),
              ),
              const SizedBox(height: 16),

              // Form (Dropdown)
              DropdownButtonFormField<String>(
                value: _selectedForm,
                decoration: const InputDecoration(
                  labelText: 'Form',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.medication_liquid),
                ),
                items: _medicationForms.map((form) {
                  return DropdownMenuItem(
                    value: form,
                    child: Text(_formatEnumValue(form)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedForm = value;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Strength
              TextFormField(
                controller: _strengthController,
                decoration: const InputDecoration(
                  labelText: 'Strength',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.science),
                  hintText: 'e.g., 500mg',
                ),
              ),
              const SizedBox(height: 16),

              // Route (Dropdown)
              DropdownButtonFormField<String>(
                value: _selectedRoute,
                decoration: const InputDecoration(
                  labelText: 'Route',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.route),
                ),
                items: _medicationRoutes.map((route) {
                  return DropdownMenuItem(
                    value: route,
                    child: Text(_formatEnumValue(route)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedRoute = value;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Dispensing Unit (Dropdown)
              DropdownButtonFormField<String>(
                value: _selectedDispensingUnit,
                decoration: const InputDecoration(
                  labelText: 'Dispensing Unit',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.scale),
                ),
                items: _dispensingUnits.map((unit) {
                  return DropdownMenuItem(
                    value: unit,
                    child: Text(_formatEnumValue(unit)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedDispensingUnit = value;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Therapeutic Class (Dropdown)
              DropdownButtonFormField<String>(
                value: _selectedTherapeuticClass,
                decoration: const InputDecoration(
                  labelText: 'Therapeutic Class',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category),
                ),
                items: _therapeuticClasses.map((therapeuticClass) {
                  return DropdownMenuItem(
                    value: therapeuticClass,
                    child: Text(_formatEnumValue(therapeuticClass)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedTherapeuticClass = value;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Manufacturer
              TextFormField(
                controller: _manufacturerController,
                decoration: const InputDecoration(
                  labelText: 'Manufacturer',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.business),
                  hintText: 'e.g., Pfizer Inc.',
                ),
              ),
              const SizedBox(height: 16),

              // Requires Refrigeration (Switch)
              SwitchListTile(
                title: const Text('Requires Refrigeration'),
                subtitle: const Text('Check if medication needs to be stored in refrigerator'),
                value: _requiresRefrigeration,
                onChanged: (value) {
                  setState(() {
                    _requiresRefrigeration = value;
                  });
                },
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 8),

              // Active (Switch)
              SwitchListTile(
                title: const Text('Active'),
                subtitle: const Text('Medication is currently active and available'),
                value: _active,
                onChanged: (value) {
                  setState(() {
                    _active = value;
                  });
                },
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 16),

              // Minimum Quantity (Required)
              TextFormField(
                controller: _minQuantityController,
                decoration: const InputDecoration(
                  labelText: 'Minimum Quantity *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.warning),
                  hintText: 'Alert when inventory reaches this level',
                  helperText: 'Required: Set the minimum quantity threshold for reorder alerts',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Minimum quantity is required';
                  }
                  final quantity = int.tryParse(value.trim());
                  if (quantity == null || quantity < 0) {
                    return 'Please enter a valid number (0 or greater)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Notes
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                  hintText: 'Additional notes about the medication',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveMedication,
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
                          widget.medication != null ? 'Update Medication' : 'Add Medication',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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

