/// A drug currently tracked in the inventory.
class Drug {
  const Drug({
    this.id,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.minQuantity,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String unit;
  final int quantity;
  final int minQuantity;
  final DateTime updatedAt;

  /// True when the stock is at or below the configured minimum.
  bool get isLow => quantity <= minQuantity;

  factory Drug.fromMap(Map<String, Object?> map) {
    return Drug(
      id: map['id'] as int?,
      name: map['name'] as String,
      unit: map['unit'] as String,
      quantity: map['quantity'] as int,
      minQuantity: map['min_quantity'] as int,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'unit': unit,
      'quantity': quantity,
      'min_quantity': minQuantity,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }
}

/// One line of the daily report: a drug's closing stock and net change.
class ReportRow {
  const ReportRow({
    required this.drugId,
    required this.name,
    required this.unit,
    required this.minQuantity,
    required this.closingQuantity,
    required this.dayChange,
  });

  final int drugId;
  final String name;
  final String unit;
  final int minQuantity;
  final int closingQuantity;
  final int dayChange;

  bool get isLow => closingQuantity <= minQuantity;

  factory ReportRow.fromMap(Map<String, Object?> map) {
    return ReportRow(
      drugId: map['id'] as int,
      name: map['name'] as String,
      unit: map['unit'] as String,
      minQuantity: map['min_quantity'] as int,
      closingQuantity: map['closing_quantity'] as int,
      dayChange: map['day_change'] as int,
    );
  }
}

/// A single stock change that happened on the reported day.
class StockMovement {
  const StockMovement({
    required this.drugName,
    required this.unit,
    required this.delta,
    required this.quantityAfter,
    required this.time,
  });

  final String drugName;
  final String unit;
  final int delta;
  final int quantityAfter;
  final DateTime time;

  factory StockMovement.fromMap(Map<String, Object?> map) {
    return StockMovement(
      drugName: map['name'] as String,
      unit: map['unit'] as String,
      delta: map['delta'] as int,
      quantityAfter: map['quantity_after'] as int,
      time: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}
