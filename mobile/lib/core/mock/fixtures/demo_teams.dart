import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/mock/fixtures/demo_users.dart';
import 'package:tandem/core/mock/mock_store.dart';
import 'package:tandem/core/mock/records/team_record.dart';
import 'package:tandem/core/permissions/role.dart';

/// The demo teams, with Amina's role in each:
///
/// - Final-year project: Admin, the only one (last-Admin protection). Code QX47MP.
/// - Café Atlas: Manager.
/// - Neighbourhood cleanup: Member.
/// - Study group: Admin, with a second Admin (so demoting is allowed).
/// - Volunteers Oran: she is not a member. Join it with code HT6NQ2.
class DemoTeams {
  const DemoTeams({
    required this.finalYearProject,
    required this.cafeAtlas,
    required this.neighbourhoodCleanup,
    required this.studyGroup,
    required this.volunteersOran,
  });

  final TeamRecord finalYearProject;
  final TeamRecord cafeAtlas;
  final TeamRecord neighbourhoodCleanup;
  final TeamRecord studyGroup;
  final TeamRecord volunteersOran;

  List<TeamRecord> get all => <TeamRecord>[
    finalYearProject,
    cafeAtlas,
    neighbourhoodCleanup,
    studyGroup,
    volunteersOran,
  ];
}

/// Both codes are valid under the Neon pattern. QX47MP is the README example.
const String demoFinalYearInviteCode = 'QX47MP';
const String demoVolunteersOranInviteCode = 'HT6NQ2';

DemoTeams seedDemoTeams(MockStore store, DemoUsers u) {
  final now = store.clock.now();
  DateTime daysAgo(int days) => now.subtract(Duration(days: days));

  final finalYearProject = store.createTeam(
    name: 'Final-year project',
    createdBy: u.amina.id,
    purpose: TeamPurpose.studentProject,
    inviteCode: demoFinalYearInviteCode,
    createdAt: daysAgo(60),
  );
  store
    ..addMember(
      finalYearProject.id,
      u.sara.id,
      role: Role.manager,
      joinedAt: daysAgo(58),
    )
    ..addMember(finalYearProject.id, u.yacine.id, joinedAt: daysAgo(57))
    ..addMember(finalYearProject.id, u.karim.id, joinedAt: daysAgo(55));

  final cafeAtlas = store.createTeam(
    name: 'Café Atlas',
    createdBy: u.sara.id,
    purpose: TeamPurpose.smallBusiness,
    createdAt: daysAgo(70),
  );
  store
    ..addMember(
      cafeAtlas.id,
      u.amina.id,
      role: Role.manager,
      joinedAt: daysAgo(45),
    )
    ..addMember(cafeAtlas.id, u.karim.id, joinedAt: daysAgo(44))
    ..addMember(cafeAtlas.id, u.lina.id, joinedAt: daysAgo(40));

  final neighbourhoodCleanup = store.createTeam(
    name: 'Neighbourhood cleanup',
    createdBy: u.karim.id,
    purpose: TeamPurpose.volunteerGroup,
    createdAt: daysAgo(50),
  );
  store
    ..addMember(
      neighbourhoodCleanup.id,
      u.lina.id,
      role: Role.manager,
      joinedAt: daysAgo(49),
    )
    ..addMember(neighbourhoodCleanup.id, u.amina.id, joinedAt: daysAgo(30))
    ..addMember(neighbourhoodCleanup.id, u.nadir.id, joinedAt: daysAgo(29));

  final studyGroup = store.createTeam(
    name: 'Study group',
    createdBy: u.amina.id,
    purpose: TeamPurpose.studentProject,
    createdAt: daysAgo(20),
  );
  store
    ..addMember(
      studyGroup.id,
      u.ines.id,
      role: Role.admin,
      joinedAt: daysAgo(19),
    )
    ..addMember(studyGroup.id, u.yacine.id, joinedAt: daysAgo(18))
    ..addMember(studyGroup.id, u.nadir.id, joinedAt: daysAgo(17));

  final volunteersOran = store.createTeam(
    name: 'Volunteers Oran',
    createdBy: u.lina.id,
    purpose: TeamPurpose.volunteerGroup,
    inviteCode: demoVolunteersOranInviteCode,
    createdAt: daysAgo(15),
  );
  store
    ..addMember(
      volunteersOran.id,
      u.ines.id,
      role: Role.manager,
      joinedAt: daysAgo(14),
    )
    ..addMember(volunteersOran.id, u.nadir.id, joinedAt: daysAgo(13));

  return DemoTeams(
    finalYearProject: finalYearProject,
    cafeAtlas: cafeAtlas,
    neighbourhoodCleanup: neighbourhoodCleanup,
    studyGroup: studyGroup,
    volunteersOran: volunteersOran,
  );
}
