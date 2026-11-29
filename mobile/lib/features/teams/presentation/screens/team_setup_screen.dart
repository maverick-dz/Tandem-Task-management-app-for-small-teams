import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tandem/core/domain/enums/team_purpose.dart';
import 'package:tandem/core/l10n/l10n_extension.dart';
import 'package:tandem/core/network/error_messages.dart';
import 'package:tandem/core/router/route_names.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_button.dart';
import 'package:tandem/core/widgets/app_chip.dart';
import 'package:tandem/core/widgets/app_text_field.dart';
import 'package:tandem/core/widgets/info_banner.dart';
import 'package:tandem/features/teams/presentation/state/team_setup_controller.dart';
import 'package:tandem/features/teams/presentation/widgets/team_labels.dart';
import 'package:tandem/features/teams/presentation/widgets/teams_page.dart';

/// Screen 005 (Arabic: 073): set up a team. "Create a team" is the mode shown
/// here; choosing "Join with a code" opens the join screen.
///
/// The design also shows a "Skip" link. It is left out on purpose: a person
/// with no team is sent back to this screen by the route guard (rule 4), so
/// skipping would only loop. See the batch notes.
class TeamSetupScreen extends ConsumerStatefulWidget {
  const TeamSetupScreen({super.key});

  @override
  ConsumerState<TeamSetupScreen> createState() => _TeamSetupScreenState();
}

class _TeamSetupScreenState extends ConsumerState<TeamSetupScreen> {
  final TextEditingController _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final created = await ref
        .read(teamSetupControllerProvider.notifier)
        .submit(name: _name.text);
    if (created == null || !context.mounted) return;
    context.go(RouteNames.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(teamSetupControllerProvider);
    final controller = ref.read(teamSetupControllerProvider.notifier);
    final error = state.error;

    return TeamsPage(
      title: l10n.teams_setupTitle,
      subtitle: l10n.teams_setupSubtitle,
      onBack: context.canPop() ? context.pop : null,
      actions: <Widget>[
        AppButton(
          label: l10n.teams_createAction,
          onPressed: state.submitting ? null : _submit,
          isLoading: state.submitting,
        ),
      ],
      children: <Widget>[
        if (error != null) ...<Widget>[
          InfoBanner(
            key: const ValueKey<String>('team-setup-banner'),
            text: apiErrorMessage(l10n, error),
            icon: Icons.info_outline,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        // Keys keep each part's state when the banner above appears or goes.
        Wrap(
          key: const ValueKey<String>('team-setup-modes'),
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            AppChoiceChip(
              label: l10n.teams_createModeLabel,
              selected: true,
              onTap: null,
            ),
            AppChoiceChip(
              label: l10n.teams_joinModeLabel,
              selected: false,
              onTap: state.submitting
                  ? null
                  : () => context.pushReplacement(RouteNames.joinTeam),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          key: const ValueKey<String>('team-setup-name'),
          label: l10n.teams_teamNameLabel,
          hint: l10n.teams_teamNameHint,
          controller: _name,
          enabled: !state.submitting,
          textInputAction: TextInputAction.done,
          errorText: state.nameIssue == null
              ? null
              : l10n.teams_errorNameInvalid,
          onChanged: (_) => controller.clearMessages(),
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          header: true,
          child: Text(
            l10n.teams_purposeLabel,
            key: const ValueKey<String>('team-setup-purpose-label'),
            style: context.type.label(),
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Wrap(
          key: const ValueKey<String>('team-setup-purposes'),
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            for (final purpose in TeamPurpose.values)
              AppChoiceChip(
                label: teamPurposeLabel(l10n, purpose),
                selected: state.purpose == purpose,
                onTap: state.submitting
                    ? null
                    : () => controller.selectPurpose(purpose),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.teams_setupAdminNote, style: context.type.caption()),
      ],
    );
  }
}
