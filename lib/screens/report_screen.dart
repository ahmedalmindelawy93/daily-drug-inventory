import 'package:flutter/material.dart';

import '../data/inventory_repository.dart';
import '../models/models.dart';
import '../services/export_service.dart';
import '../strings.dart';
import '../utils/formatting.dart';
import '../widgets/report_view.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final InventoryRepository _repository = InventoryRepository.instance;
  final ExportService _export = ExportService();
  final GlobalKey _boundaryKey = GlobalKey();

  DateTime _day = DateTime.now();
  List<ReportRow> _rows = const <ReportRow>[];
  List<StockMovement> _movements = const <StockMovement>[];
  bool _loading = true;
  bool _exporting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final List<ReportRow> rows = await _repository.getReportRows(_day);
      final List<StockMovement> movements = await _repository.getMovements(
        _day,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _rows = rows;
        _movements = movements;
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

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _day = picked;
      _loading = true;
    });
    await _load();
  }

  Future<void> _exportPng() async {
    await _runExport(() async {
      final png = await _export.capturePng(_boundaryKey);
      final file = await _export.saveToCache(
        png,
        'inventory_${dayKey(_day)}.png',
      );
      await _export.share(
        file,
        mimeType: 'image/png',
        subject: '${Strings.dailyReport} ${dayKey(_day)}',
      );
    });
  }

  Future<void> _exportPdf() async {
    await _runExport(() async {
      final png = await _export.capturePng(_boundaryKey);
      final pdf = await _export.buildPdf(png);
      final file = await _export.saveToCache(
        pdf,
        'inventory_${dayKey(_day)}.pdf',
      );
      await _export.share(
        file,
        mimeType: 'application/pdf',
        subject: '${Strings.dailyReport} ${dayKey(_day)}',
      );
    });
  }

  Future<void> _runExport(Future<void> Function() action) async {
    if (_exporting) {
      return;
    }
    setState(() => _exporting = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        _showMessage('${Strings.exportFailed}: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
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
          child: Text(error, textAlign: TextAlign.center),
        ),
      );
    }
    return SingleChildScrollView(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: ReportView(day: _day, rows: _rows, movements: _movements),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool canExport = !_loading && _error == null && !_exporting;
    return Scaffold(
      appBar: AppBar(
        title: const Text(Strings.dailyReport),
        actions: <Widget>[
          TextButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month),
            label: Text(formatDate(_day)),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(child: _buildBody()),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: canExport ? _exportPdf : null,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text(Strings.exportPdf),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: canExport ? _exportPng : null,
                      icon: const Icon(Icons.image),
                      label: const Text(Strings.exportPng),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
