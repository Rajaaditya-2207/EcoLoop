/// Represents a single scanned item from Gemini response
class ScannedItem {
  final String item;
  final String material;
  final int points;

  const ScannedItem({
    required this.item,
    required this.material,
    required this.points,
  });

  factory ScannedItem.fromJson(Map<String, dynamic> json) {
    return ScannedItem(
      item: json['item'] as String,
      material: json['material'] as String,
      points: json['points'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
    'item': item,
    'material': material,
    'points': points,
  };
}

/// Multi-item scan result from Gemini 2.5 Flash
class ScanResult {
  final List<ScannedItem> items;
  final int totalPoints;
  final int itemCount;
  final String funFact;
  final String campusTip;
  final String? error;

  const ScanResult({
    required this.items,
    required this.totalPoints,
    required this.itemCount,
    required this.funFact,
    required this.campusTip,
    this.error,
  });

  bool get isError => error != null;
  bool get isSuccess => error == null && items.isNotEmpty;

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    // Check for error response
    if (json.containsKey('error')) {
      return ScanResult(
        items: [],
        totalPoints: 0,
        itemCount: 0,
        funFact: '',
        campusTip: '',
        error: json['error'] as String,
      );
    }

    final itemsList = (json['items'] as List<dynamic>)
        .map((item) => ScannedItem.fromJson(item as Map<String, dynamic>))
        .toList();

    return ScanResult(
      items: itemsList,
      totalPoints: json['total_points'] as int,
      itemCount: json['item_count'] as int,
      funFact: json['fun_fact'] as String,
      campusTip: json['campus_tip'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    if (isError) {
      return {'error': error};
    }
    return {
      'items': items.map((item) => item.toJson()).toList(),
      'total_points': totalPoints,
      'item_count': itemCount,
      'fun_fact': funFact,
      'campus_tip': campusTip,
    };
  }

  /// Factory for error response
  factory ScanResult.error(String errorMessage) {
    return ScanResult(
      items: [],
      totalPoints: 0,
      itemCount: 0,
      funFact: '',
      campusTip: '',
      error: errorMessage,
    );
  }
}
