import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/user_record.dart';

/// The shared password of every demo account. It exists only in memory and in
/// this source file, and it is never stored or logged. Not a real secret.
const String demoPassword = 'tandem-demo-1';

/// The demo accounts. Names are placeholders and the domain is reserved, so no
/// real person or mailbox is involved.
///
/// Ines has a mixed Arabic and Latin name and Nadir an Arabic one, on purpose,
/// to try right-to-left layout.
class DemoUsers {
  const DemoUsers({
    required this.amina,
    required this.sara,
    required this.yacine,
    required this.karim,
    required this.lina,
    required this.nadir,
    required this.ines,
    required this.omar,
  });

  /// The main demo account.
  final UserRecord amina;
  final UserRecord sara;
  final UserRecord yacine;
  final UserRecord karim;
  final UserRecord lina;

  /// The member-only account: a plain member in every team he is in.
  final UserRecord nadir;
  final UserRecord ines;

  /// No teams and no alerts: the empty-state account.
  final UserRecord omar;

  List<UserRecord> get all => <UserRecord>[
    amina,
    sara,
    yacine,
    karim,
    lina,
    nadir,
    ines,
    omar,
  ];
}

DemoUsers seedDemoUsers(MockStore store) {
  final now = store.clock.now();

  UserRecord add(String fullName, String mailbox, int daysAgo) => store.addUser(
    fullName: fullName,
    email: '$mailbox@tandem.example',
    password: demoPassword,
    createdAt: now.subtract(Duration(days: daysAgo)),
  );

  return DemoUsers(
    amina: add('Amina', 'amina', 90),
    sara: add('Sara', 'sara', 88),
    yacine: add('Yacine', 'yacine', 80),
    karim: add('Karim', 'karim', 75),
    lina: add('Lina', 'lina', 70),
    nadir: add('نذير بوزيد', 'nadir', 60),
    ines: add('إيناس Hamdi', 'ines', 55),
    omar: add('Omar', 'omar', 5),
  );
}
