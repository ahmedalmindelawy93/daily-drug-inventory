import 'package:daily_drug_inventory/models/models.dart';
import 'package:daily_drug_inventory/strings.dart';
import 'package:daily_drug_inventory/widgets/report_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    ),
  );
}

void main() {
  testWidgets('ReportView shows totals, stock rows and movements', (
    WidgetTester tester,
  ) async {
    const List<ReportRow> rows = <ReportRow>[
      ReportRow(
        drugId: 1,
        name: 'Paracetamol',
        unit: 'box',
        minQuantity: 5,
        closingQuantity: 3,
        dayChange: -2,
      ),
      ReportRow(
        drugId: 2,
        name: 'Amoxicillin',
        unit: 'box',
        minQuantity: 2,
        closingQuantity: 10,
        dayChange: 0,
      ),
    ];
    final List<StockMovement> movements = <StockMovement>[
      StockMovement(
        drugName: 'Paracetamol',
        unit: 'box',
        delta: -2,
        quantityAfter: 3,
        time: DateTime(2026, 12, 7, 9, 30),
      ),
    ];

    await tester.pumpWidget(
      _wrap(
        ReportView(
          day: DateTime(2026, 12, 7),
          rows: rows,
          movements: movements,
        ),
      ),
    );

    expect(find.text(Strings.appTitle), findsOneWidget);
    expect(find.text('Amoxicillin'), findsOneWidget);
    // Paracetamol appears in the stock table and in the movements table.
    expect(find.text('Paracetamol'), findsNWidgets(2));
    expect(find.text('‎09:30'), findsOneWidget);
    expect(find.textContaining(Strings.lowStockCount), findsOneWidget);
    expect(find.text(Strings.noMovements), findsNothing);
  });

  testWidgets('ReportView shows empty-state messages', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        ReportView(
          day: DateTime(2026, 12, 7),
          rows: const <ReportRow>[],
          movements: const <StockMovement>[],
        ),
      ),
    );

    expect(find.text(Strings.noDrugsForDate), findsOneWidget);
    expect(find.text(Strings.noMovements), findsOneWidget);
  });
}
