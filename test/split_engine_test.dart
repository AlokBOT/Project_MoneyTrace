/// MoneyTrace - Split Engine Unit Tests
library;

/// Tests the core "Lock and Recalculate" algorithm per the TDD spec:
/// - Equal split among N participants
/// - Lock one participant, verify recalculation
/// - Lock multiple participants, verify remaining balance
/// - Edge case: locked total exceeds bill (validation failure)
/// - Rounding: cents are properly handled
import 'package:flutter_test/flutter_test.dart';
import 'package:moneytrace/services/split_engine_service.dart';
import 'package:moneytrace/models/participant_model.dart';

void main() {
  late SplitEngineService engine;

  setUp(() {
    engine = SplitEngineService();
  });

  group('Initial Split', () {
    test('should split equally among 3 participants', () {
      final result = engine.initialSplit(300.0, ['Alice', 'Bob', 'Charlie']);

      expect(result.length, 3);
      expect(result[0].amountOwed, 100.0);
      expect(result[1].amountOwed, 100.0);
      expect(result[2].amountOwed, 100.0);
      expect(result.every((p) => !p.isLocked), true);
      expect(result.every((p) => !p.hasPaidBack), true);
    });

    test('should handle rounding — assign remainder to first person', () {
      final result = engine.initialSplit(100.0, ['Alice', 'Bob', 'Charlie']);

      // 100 / 3 = 33.33... → first gets 33.34, others get 33.33
      final total = result.fold(0.0, (sum, p) => sum + p.amountOwed);
      expect(total, closeTo(100.0, 0.01));
      expect(result[0].amountOwed, greaterThanOrEqualTo(result[1].amountOwed));
    });

    test('should return empty list for no participants', () {
      final result = engine.initialSplit(100.0, []);
      expect(result, isEmpty);
    });

    test('should handle zero bill', () {
      final result = engine.initialSplit(0.0, ['Alice', 'Bob']);
      expect(result[0].amountOwed, 0.0);
      expect(result[1].amountOwed, 0.0);
    });

    test('should handle single participant', () {
      final result = engine.initialSplit(500.0, ['Alice']);
      expect(result.length, 1);
      expect(result[0].amountOwed, 500.0);
    });
  });

  group('Lock and Recalculate', () {
    test('should lock one participant and redistribute', () {
      final initial = engine.initialSplit(300.0, ['Alice', 'Bob', 'Charlie']);

      // Lock Alice at 150
      final result = engine.lockAndRecalculate(300.0, initial, 'Alice', 150.0);

      expect(result.isValid, true);
      expect(result.lockedTotal, 150.0);

      // Find participants by name
      final alice = result.participants.firstWhere((p) => p.contactName == 'Alice');
      final bob = result.participants.firstWhere((p) => p.contactName == 'Bob');
      final charlie = result.participants.firstWhere((p) => p.contactName == 'Charlie');

      expect(alice.amountOwed, 150.0);
      expect(alice.isLocked, true);
      expect(bob.amountOwed, 75.0);  // (300 - 150) / 2
      expect(charlie.amountOwed, 75.0);
    });

    test('should lock multiple participants and redistribute to remaining', () {
      final initial = engine.initialSplit(1000.0, ['A', 'B', 'C', 'D']);

      // Lock A at 400
      var result = engine.lockAndRecalculate(1000.0, initial, 'A', 400.0);
      // Lock B at 200
      result = engine.lockAndRecalculate(1000.0, result.participants, 'B', 200.0);

      expect(result.isValid, true);
      expect(result.lockedTotal, 600.0);

      final c = result.participants.firstWhere((p) => p.contactName == 'C');
      final d = result.participants.firstWhere((p) => p.contactName == 'D');

      // Remaining: (1000 - 600) / 2 = 200 each
      expect(c.amountOwed, 200.0);
      expect(d.amountOwed, 200.0);
    });

    test('should FAIL validation when locked total exceeds bill', () {
      final initial = engine.initialSplit(200.0, ['A', 'B', 'C']);

      // Lock A at 150
      var result = engine.lockAndRecalculate(200.0, initial, 'A', 150.0);
      // Lock B at 100 — total locked = 250 > 200
      result = engine.lockAndRecalculate(200.0, result.participants, 'B', 100.0);

      expect(result.isValid, false);
      expect(result.errorMessage, isNotNull);
      expect(result.lockedTotal, 250.0);
    });
  });

  group('Unlock and Recalculate', () {
    test('should unlock a participant and redistribute evenly', () {
      final initial = engine.initialSplit(300.0, ['Alice', 'Bob', 'Charlie']);
      final locked = engine.lockAndRecalculate(300.0, initial, 'Alice', 150.0);

      // Now unlock Alice
      final result = engine.unlockAndRecalculate(
        300.0, locked.participants, 'Alice',
      );

      expect(result.isValid, true);
      // All should be unlocked and equal again
      final total = result.participants.fold(0.0, (sum, p) => sum + p.amountOwed);
      expect(total, closeTo(300.0, 0.01));
    });
  });

  group('Edge Cases', () {
    test('should handle all participants locked with exact match', () {
      final participants = [
        const Participant(contactName: 'A', amountOwed: 50, isLocked: true),
        const Participant(contactName: 'B', amountOwed: 50, isLocked: true),
      ];

      final result = engine.recalculate(100.0, participants);
      expect(result.isValid, true);
    });

    test('should handle all participants locked with mismatch', () {
      final participants = [
        const Participant(contactName: 'A', amountOwed: 60, isLocked: true),
        const Participant(contactName: 'B', amountOwed: 50, isLocked: true),
      ];

      // Total locked = 110 > 100
      final result = engine.recalculate(100.0, participants);
      expect(result.isValid, false);
    });

    test('total of all amounts should always equal the bill', () {
      final result = engine.initialSplit(999.99, ['A', 'B', 'C', 'D', 'E', 'F', 'G']);
      final total = result.fold(0.0, (sum, p) => sum + p.amountOwed);
      expect(total, closeTo(999.99, 0.01));
    });
  });
}
