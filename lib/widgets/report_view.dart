import 'package:flutter/material.dart';

import '../models/models.dart';
import '../strings.dart';
import '../utils/formatting.dart';

/// The printable daily report. This exact widget is what gets exported as
/// PNG / PDF, so it always draws on a white background with dark text.
class ReportView extends StatelessWidget {
  const ReportView({
    super.key,
    required this.day,
    required this.rows,
    required this.movements,
  });

  final DateTime day;
  final List<ReportRow> rows;
  final List<StockMovement> movements;

  static const Color _headerColor = Color(0xFFD7EEEE);
  static const Color _lowColor = Color(0xFFB3261E);
  static const Color _textColor = Color(0xFF1B1B1B);

  @override
  Widget build(BuildContext context) {
    final int lowCount = rows.where((ReportRow row) => row.isLow).length;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: _textColor, fontSize: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text(
              Strings.appTitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '${Strings.dailyReport}  -  ${formatDate(day)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            Text(
              '${Strings.totalDrugs}: ${plainNumber(rows.length)}'
              '    ${Strings.lowStockCount}: ${plainNumber(lowCount)}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            _buildStockTable(),
            const SizedBox(height: 20),
            const Text(
              Strings.movementsTitle,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildMovements(),
          ],
        ),
      ),
    );
  }

  Widget _buildStockTable() {
    if (rows.isEmpty) {
      return const Text(Strings.noDrugsForDate, textAlign: TextAlign.center);
    }
    return Table(
      columnWidths: const <int, TableColumnWidth>{
        0: FlexColumnWidth(3),
        1: FlexColumnWidth(1.4),
        2: FlexColumnWidth(1.4),
        3: FlexColumnWidth(1.4),
      },
      border: TableBorder.all(color: Colors.black38, width: 0.5),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: <TableRow>[
        TableRow(
          decoration: const BoxDecoration(color: _headerColor),
          children: <Widget>[
            _cell(Strings.drugName, bold: true, align: TextAlign.start),
            _cell(Strings.unit, bold: true),
            _cell(Strings.closingStock, bold: true),
            _cell(Strings.dayChange, bold: true),
          ],
        ),
        for (final ReportRow row in rows)
          TableRow(
            children: <Widget>[
              _cell(row.name, align: TextAlign.start),
              _cell(row.unit),
              _cell(
                plainNumber(row.closingQuantity),
                bold: true,
                color: row.isLow ? _lowColor : null,
              ),
              _cell(signedNumber(row.dayChange)),
            ],
          ),
      ],
    );
  }

  Widget _buildMovements() {
    if (movements.isEmpty) {
      return const Text(Strings.noMovements);
    }
    return Table(
      columnWidths: const <int, TableColumnWidth>{
        0: FlexColumnWidth(1.2),
        1: FlexColumnWidth(3),
        2: FlexColumnWidth(1.2),
        3: FlexColumnWidth(1.4),
      },
      border: TableBorder.all(color: Colors.black38, width: 0.5),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: <TableRow>[
        TableRow(
          decoration: const BoxDecoration(color: _headerColor),
          children: <Widget>[
            _cell(Strings.time, bold: true),
            _cell(Strings.drugName, bold: true, align: TextAlign.start),
            _cell(Strings.quantity, bold: true),
            _cell(Strings.afterMovement, bold: true),
          ],
        ),
        for (final StockMovement m in movements)
          TableRow(
            children: <Widget>[
              _cell(formatTime(m.time)),
              _cell(m.drugName, align: TextAlign.start),
              _cell(signedNumber(m.delta)),
              _cell(plainNumber(m.quantityAfter)),
            ],
          ),
      ],
    );
  }

  Widget _cell(
    String text, {
    bool bold = false,
    Color? color,
    TextAlign align = TextAlign.center,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          color: color,
        ),
      ),
    );
  }
}
