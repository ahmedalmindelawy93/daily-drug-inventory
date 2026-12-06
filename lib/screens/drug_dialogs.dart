import 'package:flutter/material.dart';

import '../models/models.dart';
import '../strings.dart';
import '../utils/formatting.dart';

/// Values entered in the add/edit drug form.
class DrugFormResult {
  const DrugFormResult({
    required this.name,
    required this.unit,
    required this.quantity,
    required this.minQuantity,
  });

  final String name;
  final String unit;
  final int quantity;
  final int minQuantity;
}

String? _requiredText(String? value) {
  if (value == null || value.trim().isEmpty) {
    return Strings.requiredField;
  }
  return null;
}

String? _nonNegativeNumber(String? value) {
  final int? parsed = parseIntLoose(value ?? '');
  if (parsed == null || parsed < 0) {
    return Strings.invalidNumber;
  }
  return null;
}

/// Dialog used both to add a new drug and to edit an existing one.
/// When editing, the quantity is changed from the list, not here.
class DrugFormDialog extends StatefulWidget {
  const DrugFormDialog({super.key, this.initial});

  final Drug? initial;

  @override
  State<DrugFormDialog> createState() => _DrugFormDialogState();
}

class _DrugFormDialogState extends State<DrugFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _unit;
  late final TextEditingController _quantity;
  late final TextEditingController _minQuantity;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final Drug? drug = widget.initial;
    _name = TextEditingController(text: drug?.name ?? '');
    _unit = TextEditingController(text: drug?.unit ?? '');
    _quantity = TextEditingController(text: drug == null ? '0' : '');
    _minQuantity = TextEditingController(
      text: drug == null ? '0' : drug.minQuantity.toString(),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    _quantity.dispose();
    _minQuantity.dispose();
    super.dispose();
  }

  void _submit() {
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    Navigator.of(context).pop(
      DrugFormResult(
        name: _name.text.trim(),
        unit: _unit.text.trim(),
        quantity: _isEdit ? 0 : (parseIntLoose(_quantity.text) ?? 0),
        minQuantity: parseIntLoose(_minQuantity.text) ?? 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEdit ? Strings.editDrug : Strings.addDrug),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: Strings.drugName),
                textInputAction: TextInputAction.next,
                validator: _requiredText,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _unit,
                decoration: const InputDecoration(labelText: Strings.unit),
                textInputAction: TextInputAction.next,
                validator: _requiredText,
              ),
              if (!_isEdit) ...<Widget>[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _quantity,
                  decoration: const InputDecoration(
                    labelText: Strings.quantity,
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: _nonNegativeNumber,
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _minQuantity,
                decoration: const InputDecoration(
                  labelText: Strings.minQuantity,
                ),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                validator: _nonNegativeNumber,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(Strings.cancel),
        ),
        FilledButton(onPressed: _submit, child: const Text(Strings.save)),
      ],
    );
  }
}

/// Dialog that sets a drug's stock to an exact number.
class QuantityDialog extends StatefulWidget {
  const QuantityDialog({super.key, required this.drug});

  final Drug drug;

  @override
  State<QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<QuantityDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.drug.quantity.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    Navigator.of(context).pop(parseIntLoose(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.drug.name),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: Strings.quantity),
          keyboardType: TextInputType.number,
          validator: _nonNegativeNumber,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(Strings.cancel),
        ),
        FilledButton(onPressed: _submit, child: const Text(Strings.save)),
      ],
    );
  }
}
