import 'package:flutter/material.dart';

import '../data/inventory_repository.dart';
import '../models/models.dart';
import '../strings.dart';
import '../utils/formatting.dart';
import 'drug_dialogs.dart';
import 'report_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final InventoryRepository _repository = InventoryRepository.instance;

  List<Drug> _drugs = const <Drug>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final List<Drug> drugs = await _repository.getDrugs();
      if (!mounted) {
        return;
      }
      setState(() {
        _drugs = drugs;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = '${Strings.loadFailed}: $e';
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs a database change, reports failures, then reloads the list.
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on DuplicateDrugException {
      if (mounted) {
        _showMessage(Strings.duplicateDrug);
      }
    } catch (e) {
      if (mounted) {
        _showMessage('${Strings.operationFailed}: $e');
      }
    }
    await _load();
  }

  Future<void> _addDrug() async {
    final DrugFormResult? result = await showDialog<DrugFormResult>(
      context: context,
      builder: (BuildContext context) => const DrugFormDialog(),
    );
    if (result == null) {
      return;
    }
    await _run(
      () => _repository.addDrug(
        name: result.name,
        unit: result.unit,
        quantity: result.quantity,
        minQuantity: result.minQuantity,
      ),
    );
  }

  Future<void> _editDrug(Drug drug) async {
    final DrugFormResult? result = await showDialog<DrugFormResult>(
      context: context,
      builder: (BuildContext context) => DrugFormDialog(initial: drug),
    );
    final int? id = drug.id;
    if (result == null || id == null) {
      return;
    }
    await _run(
      () => _repository.updateDrugDetails(
        id: id,
        name: result.name,
        unit: result.unit,
        minQuantity: result.minQuantity,
      ),
    );
  }

  Future<void> _deleteDrug(Drug drug) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text(Strings.deleteTitle),
        content: Text(Strings.deleteConfirm(drug.name)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(Strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(Strings.delete),
          ),
        ],
      ),
    );
    final int? id = drug.id;
    if (confirmed != true || id == null) {
      return;
    }
    await _run(() => _repository.deleteDrug(id));
  }

  Future<void> _setQuantity(Drug drug) async {
    final int? value = await showDialog<int>(
      context: context,
      builder: (BuildContext context) => QuantityDialog(drug: drug),
    );
    final int? id = drug.id;
    if (value == null || id == null) {
      return;
    }
    await _run(() => _repository.setQuantity(id, value));
  }

  Future<void> _adjust(Drug drug, int delta) async {
    final int? id = drug.id;
    if (id == null) {
      return;
    }
    await _run(() => _repository.adjustQuantity(id, delta));
  }

  Future<void> _openReport() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const ReportScreen(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final String? error = _error;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  setState(() => _loading = true);
                  _load();
                },
                child: const Text(Strings.retry),
              ),
            ],
          ),
        ),
      );
    }
    if (_drugs.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(Strings.noDrugs, textAlign: TextAlign.center),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
      itemCount: _drugs.length,
      itemBuilder: (BuildContext context, int index) {
        final Drug drug = _drugs[index];
        return _DrugCard(
          drug: drug,
          onIncrement: () => _adjust(drug, 1),
          onDecrement: () => _adjust(drug, -1),
          onSetQuantity: () => _setQuantity(drug),
          onEdit: () => _editDrug(drug),
          onDelete: () => _deleteDrug(drug),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(Strings.appTitle),
        actions: <Widget>[
          IconButton(
            tooltip: Strings.dailyReport,
            icon: const Icon(Icons.assessment_outlined),
            onPressed: _openReport,
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addDrug,
        icon: const Icon(Icons.add),
        label: const Text(Strings.addDrug),
      ),
    );
  }
}

enum _DrugAction { edit, delete }

class _DrugCard extends StatelessWidget {
  const _DrugCard({
    required this.drug,
    required this.onIncrement,
    required this.onDecrement,
    required this.onSetQuantity,
    required this.onEdit,
    required this.onDelete,
  });

  final Drug drug;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onSetQuantity;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool low = drug.isLow;
    final Color? quantityColor = low ? theme.colorScheme.error : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(drug.name, style: theme.textTheme.titleMedium),
                ),
                PopupMenuButton<_DrugAction>(
                  onSelected: (_DrugAction action) {
                    switch (action) {
                      case _DrugAction.edit:
                        onEdit();
                      case _DrugAction.delete:
                        onDelete();
                    }
                  },
                  itemBuilder: (BuildContext context) =>
                      const <PopupMenuEntry<_DrugAction>>[
                        PopupMenuItem<_DrugAction>(
                          value: _DrugAction.edit,
                          child: Text(Strings.edit),
                        ),
                        PopupMenuItem<_DrugAction>(
                          value: _DrugAction.delete,
                          child: Text(Strings.delete),
                        ),
                      ],
                ),
              ],
            ),
            Text(
              '${Strings.unit}: ${drug.unit}   •   '
              '${Strings.minQuantity}: ${plainNumber(drug.minQuantity)}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                IconButton.filledTonal(
                  tooltip: Strings.decrease,
                  onPressed: drug.quantity > 0 ? onDecrement : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: InkWell(
                    onTap: onSetQuantity,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        plainNumber(drug.quantity),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: quantityColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: Strings.increase,
                  onPressed: onIncrement,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            if (low)
              Text(
                Strings.lowStock,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
