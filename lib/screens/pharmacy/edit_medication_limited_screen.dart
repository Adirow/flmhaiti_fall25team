import 'package:flutter/material.dart';
import 'package:flmhaiti_fall25team/models/medication.dart';
import 'package:flmhaiti_fall25team/services/medication_service.dart';

class EditMedicationLimitedScreen extends StatefulWidget {
  final Medication medication;

  const EditMedicationLimitedScreen({
    super.key,
    required this.medication,
  });

  @override
  State<EditMedicationLimitedScreen> createState() => _EditMedicationLimitedScreenState();
}

class _EditMedicationLimitedScreenState extends State<EditMedicationLimitedScreen> {
  final _formKey = GlobalKey<FormState>();
  final _medicationService = MedicationService();
  final _minQuantityController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isLoading = false;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    _minQuantityController.text = widget.medication.minQuantity?.toString() ?? '';
    _notesController.text = widget.medication.notes ?? '';
    _active = widget.medication.active ?? true;
  }

  @override
  void dispose() {
    _minQuantityController.dispose();
    _notesController.dispose();
    super.dispose();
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
        'min_quantity': minQuantity,
        'notes': _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        'active': _active,
      };

      await _medicationService.updateMedication(
        widget.medication.id,
        medicationData,
      );

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Medication updated successfully'),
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
        title: const Text('Edit Medication'),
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
                'Edit Medication',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.medication.genericName ?? 'Unknown'}${widget.medication.brandName != null ? ' (${widget.medication.brandName})' : ''}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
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
                        'Only minimum quantity, notes, and active status can be edited. Other fields are locked after creation.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Minimum Quantity
              TextFormField(
                controller: _minQuantityController,
                decoration: InputDecoration(
                  labelText: 'Minimum Quantity *',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.warning),
                  hintText: 'Alert when inventory reaches this level',
                  helperText: 'Required: Set the minimum quantity threshold for reorder alerts',
                  suffixText: widget.medication.dispensingUnit != null
                      ? widget.medication.dispensingUnit
                      : null,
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

              // Active Status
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

              // Notes
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                  hintText: 'Additional notes about the medication',
                ),
                maxLines: 5,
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
                      : const Text(
                          'Update Medication',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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

