import 'package:flutter_test/flutter_test.dart';
import 'package:ecoloop/models/scan_result.dart';

void main() {
  group('ScanResult', () {
    test('parses multi-item success response correctly', () {
      final json = {
        'items': [
          {'item': 'Plastic Bottle', 'material': 'Plastic', 'points': 10},
          {'item': 'Aluminum Can', 'material': 'Metal', 'points': 15},
        ],
        'total_points': 25,
        'item_count': 2,
        'fun_fact': 'Test fact',
        'campus_tip': 'Test tip',
      };

      final result = ScanResult.fromJson(json);

      expect(result.isSuccess, true);
      expect(result.isError, false);
      expect(result.items.length, 2);
      expect(result.totalPoints, 25);
      expect(result.itemCount, 2);
      expect(result.items[0].item, 'Plastic Bottle');
      expect(result.items[1].material, 'Metal');
    });

    test('parses error response correctly', () {
      final json = {'error': 'NON_WASTE_DETECTED'};

      final result = ScanResult.fromJson(json);

      expect(result.isError, true);
      expect(result.isSuccess, false);
      expect(result.error, 'NON_WASTE_DETECTED');
      expect(result.items.isEmpty, true);
    });

    test('factory error constructor works', () {
      final result = ScanResult.error('TEST_ERROR');

      expect(result.isError, true);
      expect(result.error, 'TEST_ERROR');
    });

    test('toJson round-trips correctly', () {
      final original = ScanResult.fromJson({
        'items': [
          {'item': 'Paper', 'material': 'Paper', 'points': 5},
        ],
        'total_points': 5,
        'item_count': 1,
        'fun_fact': 'Fact',
        'campus_tip': 'Tip',
      });

      final json = original.toJson();
      final restored = ScanResult.fromJson(json);

      expect(restored.totalPoints, original.totalPoints);
      expect(restored.items.length, original.items.length);
    });
  });

  group('ScannedItem', () {
    test('parses from JSON', () {
      final json = {
        'item': 'Glass Bottle',
        'material': 'Glass',
        'points': 12,
      };

      final item = ScannedItem.fromJson(json);

      expect(item.item, 'Glass Bottle');
      expect(item.material, 'Glass');
      expect(item.points, 12);
    });

    test('serializes to JSON', () {
      const item = ScannedItem(
        item: 'E-Waste Charger',
        material: 'E-Waste',
        points: 25,
      );

      final json = item.toJson();

      expect(json['item'], 'E-Waste Charger');
      expect(json['material'], 'E-Waste');
      expect(json['points'], 25);
    });
  });
}
