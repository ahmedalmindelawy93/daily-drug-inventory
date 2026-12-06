import 'package:daily_drug_inventory/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Drug', () {
    test('toMap and fromMap round-trip', () {
      final Drug drug = Drug(
        id: 3,
        name: 'Paracetamol',
        unit: 'box',
        quantity: 12,
        minQuantity: 5,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );
      final Drug copy = Drug.fromMap(drug.toMap());
      expect(copy.id, 3);
      expect(copy.name, 'Paracetamol');
      expect(copy.unit, 'box');
      expect(copy.quantity, 12);
      expect(copy.minQuantity, 5);
      expect(copy.updatedAt, drug.updatedAt);
    });

    test('isLow is true at or below the minimum', () {
      Drug make(int quantity) => Drug(
        name: 'X',
        unit: 'u',
        quantity: quantity,
        minQuantity: 5,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      );
      expect(make(6).isLow, isFalse);
      expect(make(5).isLow, isTrue);
      expect(make(0).isLow, isTrue);
    });
  });

  group('ReportRow', () {
    test('fromMap reads database column names', () {
      final ReportRow row = ReportRow.fromMap(<String, Object?>{
        'id': 1,
        'name': 'Amoxicillin',
        'unit': 'strip',
        'min_quantity': 4,
        'closing_quantity': 3,
        'day_change': -2,
      });
      expect(row.drugId, 1);
      expect(row.name, 'Amoxicillin');
      expect(row.closingQuantity, 3);
      expect(row.dayChange, -2);
      expect(row.isLow, isTrue);
    });
  });

  group('StockMovement', () {
    test('fromMap reads database column names', () {
      final StockMovement movement = StockMovement.fromMap(<String, Object?>{
        'name': 'Ibuprofen',
        'unit': 'box',
        'delta': 7,
        'quantity_after': 17,
        'created_at': 1700000000000,
      });
      expect(movement.drugName, 'Ibuprofen');
      expect(movement.delta, 7);
      expect(movement.quantityAfter, 17);
      expect(
        movement.time,
        DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );
    });
  });
}
