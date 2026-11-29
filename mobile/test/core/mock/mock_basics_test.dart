import 'package:flutter_test/flutter_test.dart';
import 'package:tandem/core/domain/constraints/neon_constraints.dart';
import 'package:tandem/core/mock/mock_clock.dart';
import 'package:tandem/core/mock/mock_controls.dart';
import 'package:tandem/core/mock/mock_ids.dart';
import 'package:tandem/core/network/api_error.dart';

final RegExp _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  group('MockClock', () {
    test('the system clock gives UTC', () {
      expect(const SystemMockClock().now().isUtc, isTrue);
    });

    test('the manual clock starts where asked and is UTC', () {
      final clock = ManualMockClock(DateTime(2026, 11, 28, 12));
      expect(clock.now().isUtc, isTrue);
    });

    test('advance moves it, also backwards, and set replaces it', () {
      final clock = ManualMockClock(DateTime.utc(2026, 11, 28, 12));
      clock.advance(const Duration(minutes: 31));
      expect(clock.now(), DateTime.utc(2026, 11, 28, 12, 31));
      clock.advance(const Duration(minutes: -1));
      expect(clock.now(), DateTime.utc(2026, 11, 28, 12, 30));
      clock.set(DateTime.utc(2027));
      expect(clock.now(), DateTime.utc(2027));
    });

    test('it does not move on its own', () {
      final clock = ManualMockClock(DateTime.utc(2026, 11, 28));
      expect(clock.now(), clock.now());
    });
  });

  group('MockIdGenerator', () {
    test('ids have the UUID version 4 format', () {
      final ids = MockIdGenerator();
      for (var i = 0; i < 50; i++) {
        expect(ids.next(), matches(_uuid));
      }
    });

    test('ids are unique', () {
      final ids = MockIdGenerator();
      final seen = <String>{for (var i = 0; i < 2000; i++) ids.next()};
      expect(seen, hasLength(2000));
    });

    test('the same seed gives the same sequence, another seed does not', () {
      final a = MockIdGenerator(seed: 7);
      final b = MockIdGenerator(seed: 7);
      final c = MockIdGenerator(seed: 8);
      final firstA = a.next();
      expect(firstA, b.next());
      expect(firstA, isNot(c.next()));
    });

    test('invite codes match the Neon pattern', () {
      final ids = MockIdGenerator();
      for (var i = 0; i < 200; i++) {
        final code = ids.inviteCode(isTaken: (_) => false);
        expect(code, hasLength(inviteCodeLength));
        expect(inviteCodePattern.hasMatch(code), isTrue, reason: code);
      }
    });

    test('invite codes avoid taken codes', () {
      final ids = MockIdGenerator();
      final taken = <String>{};
      for (var i = 0; i < 300; i++) {
        final code = ids.inviteCode(isTaken: taken.contains);
        expect(taken.add(code), isTrue, reason: 'duplicate $code');
      }
    });

    test('invite codes give up with a StateError when none is free', () {
      final ids = MockIdGenerator();
      expect(() => ids.inviteCode(isTaken: (_) => true), throwsStateError);
    });
  });

  group('MockControls', () {
    test('instant never waits or fails', () async {
      final controls = MockControls.instant();
      await controls.simulate();
      expect(controls.latency, Duration.zero);
      expect(controls.failNetwork, isFalse);
    });

    test('failNetwork makes every call throw a network error', () async {
      final controls = MockControls.instant()..failNetwork = true;
      for (var i = 0; i < 3; i++) {
        await expectLater(
          controls.simulate(),
          throwsA(
            isA<ApiError>().having((e) => e.isNetwork, 'isNetwork', isTrue),
          ),
        );
      }
      controls.failNetwork = false;
      await controls.simulate();
    });

    test('failNext fails only the next calls, then recovers', () async {
      final controls = MockControls.instant()..failNext(2);
      await expectLater(controls.simulate(), throwsA(isA<ApiError>()));
      await expectLater(controls.simulate(), throwsA(isA<ApiError>()));
      await controls.simulate();
    });

    test('failNext defaults to one call', () async {
      final controls = MockControls.instant()..failNext();
      await expectLater(controls.simulate(), throwsA(isA<ApiError>()));
      await controls.simulate();
    });

    test('a short latency still completes', () async {
      final controls = MockControls(latency: const Duration(milliseconds: 1));
      await controls.simulate();
    });
  });
}
