import 'dart:math';

import 'package:tandem/core/domain/constraints/neon_constraints.dart';

/// Makes the ids and invite codes of the mock layer.
///
/// The same [seed] gives the same sequence, so fixtures are stable. Ids look
/// like version 4 UUIDs, as Neon's `gen_random_uuid()` makes them, and an id
/// is never handed out twice by one generator. There is no `uuid` package in
/// the project, so this is hand-written.
class MockIdGenerator {
  MockIdGenerator({int seed = 20261128}) : _random = Random(seed);

  final Random _random;
  final Set<String> _issued = <String>{};

  static const int _maxInviteAttempts = 1000;

  /// A new unique id such as `3f2b8c1e-5d4a-4e7b-9a10-6c2d8e4f1a3b`.
  String next() {
    while (true) {
      final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
      bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
      bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant
      final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      final id =
          '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
          '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
          '${hex.substring(20)}';
      if (_issued.add(id)) return id;
    }
  }

  /// A new invite code of six characters from the Neon alphabet. [isTaken]
  /// tells whether a code already belongs to a team, so codes stay unique.
  String inviteCode({required bool Function(String code) isTaken}) {
    for (var attempt = 0; attempt < _maxInviteAttempts; attempt++) {
      final code = String.fromCharCodes(
        List<int>.generate(
          inviteCodeLength,
          (_) => inviteCodeAlphabet.codeUnitAt(
            _random.nextInt(inviteCodeAlphabet.length),
          ),
        ),
      );
      if (!isTaken(code)) return code;
    }
    throw StateError('Could not find a free invite code.');
  }
}
