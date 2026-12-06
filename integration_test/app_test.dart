// Runs on a device or emulator:
//   flutter test integration_test
//
// Covers what unit tests cannot: the real SQLite database, persistence across
// re-opening the database, and PNG / PDF generation.
import 'package:daily_drug_inventory/data/inventory_repository.dart';
import 'package:daily_drug_inventory/models/models.dart';
import 'package:daily_drug_inventory/services/export_service.dart';
import 'package:daily_drug_inventory/widgets/report_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('database: add, update, persist across reopen, report', (
    WidgetTester tester,
  ) async {
    final String folder = await getDatabasesPath();
    final String path = p.join(
      folder,
      'integration_${DateTime.now().microsecondsSinceEpoch}.db',
    );

    final InventoryRepository first = InventoryRepository(databasePath: path);
    final int id = await first.addDrug(
      name: 'Paracetamol',
      unit: 'box',
      quantity: 10,
      minQuantity: 3,
    );
    await first.adjustQuantity(id, -4);
    await first.setQuantity(id, 8);

    final List<Drug> before = await first.getDrugs();
    expect(before, hasLength(1));
    expect(before.first.quantity, 8);

    // Duplicate names (case-insensitive) are rejected.
    await expectLater(
      first.addDrug(
        name: 'paracetamol',
        unit: 'box',
        quantity: 1,
        minQuantity: 0,
      ),
      throwsA(isA<DuplicateDrugException>()),
    );

    // Quantity never goes below zero.
    final int otherId = await first.addDrug(
      name: 'Ibuprofen',
      unit: 'strip',
      quantity: 2,
      minQuantity: 1,
    );
    await first.adjustQuantity(otherId, -100);
    final List<Drug> afterFloor = await first.getDrugs();
    expect(
      afterFloor.firstWhere((Drug d) => d.name == 'Ibuprofen').quantity,
      0,
    );

    // "Restart": close the database and open it again from the same file.
    await first.close();
    final InventoryRepository second = InventoryRepository(databasePath: path);
    final List<Drug> after = await second.getDrugs();
    expect(after, hasLength(2));
    expect(after.firstWhere((Drug d) => d.name == 'Paracetamol').quantity, 8);

    // Today's report: closing stock 8, net change 10 - 4 + 2 = 8.
    final List<ReportRow> rows = await second.getReportRows(DateTime.now());
    final ReportRow paracetamol = rows.firstWhere(
      (ReportRow r) => r.name == 'Paracetamol',
    );
    expect(paracetamol.closingQuantity, 8);
    expect(paracetamol.dayChange, 8);

    final List<StockMovement> movements = await second.getMovements(
      DateTime.now(),
    );
    expect(movements.where((StockMovement m) => m.drugName == 'Paracetamol'), hasLength(3));

    // A date before anything existed reports no drugs.
    final List<ReportRow> past = await second.getReportRows(DateTime(2000));
    expect(past, isEmpty);

    await second.close();
    await deleteDatabase(path);
  });

  testWidgets('export: PNG and PDF are produced', (WidgetTester tester) async {
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RepaintBoundary(
              key: key,
              child: ReportView(
                day: DateTime.now(),
                rows: const <ReportRow>[
                  ReportRow(
                    drugId: 1,
                    name: 'Paracetamol',
                    unit: 'box',
                    minQuantity: 3,
                    closingQuantity: 8,
                    dayChange: 8,
                  ),
                ],
                movements: const <StockMovement>[],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final ExportService service = ExportService();
    final png = await tester.runAsync(() => service.capturePng(key));
    expect(png, isNotNull);
    expect(png!.length, greaterThan(1000));
    expect(png.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);

    final pdf = await tester.runAsync(() => service.buildPdf(png));
    expect(pdf, isNotNull);
    expect(pdf!.length, greaterThan(1000));
    expect(String.fromCharCodes(pdf.sublist(0, 4)), '%PDF');
  });
}
