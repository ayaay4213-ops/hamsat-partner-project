import 'package:flutter_test/flutter_test.dart';
import 'package:hamsat_android_app/features/voice/domain/room_seat_layout.dart';

void main() {
  group('normalizedRoomSeatCount', () {
    test('keeps the standard room at twenty seats', () {
      expect(normalizedRoomSeatCount(20), 20);
    });

    test('supports the existing thirty-seat upgrade', () {
      expect(normalizedRoomSeatCount(30), 30);
    });

    test('clamps invalid limits to the supported range', () {
      expect(normalizedRoomSeatCount(0), 1);
      expect(normalizedRoomSeatCount(99), 30);
    });
  });

  group('normalizedRoomSeatColumns', () {
    test('uses five columns by default', () {
      expect(normalizedRoomSeatColumns(5), 5);
    });

    test('allows six columns for a denser room layout', () {
      expect(normalizedRoomSeatColumns(6), 6);
    });

    test('prevents narrow or excessively wide grids', () {
      expect(normalizedRoomSeatColumns(2), 5);
      expect(normalizedRoomSeatColumns(9), 6);
    });
  });
}
