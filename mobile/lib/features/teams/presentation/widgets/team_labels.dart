import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/permissions/role.dart';
import 'package:tandem/l10n/app_localizations.dart';

/// The translated name of a team purpose.
String teamPurposeLabel(AppLocalizations l10n, TeamPurpose purpose) =>
    switch (purpose) {
      TeamPurpose.studentProject => l10n.teams_purposeStudentProject,
      TeamPurpose.smallBusiness => l10n.teams_purposeSmallBusiness,
      TeamPurpose.volunteerGroup => l10n.teams_purposeVolunteerGroup,
      TeamPurpose.other => l10n.teams_purposeOther,
    };

/// The translated name of a role.
String teamRoleLabel(AppLocalizations l10n, Role role) => switch (role) {
  Role.admin => l10n.teams_roleAdmin,
  Role.manager => l10n.teams_roleManager,
  Role.member => l10n.teams_roleMember,
};
