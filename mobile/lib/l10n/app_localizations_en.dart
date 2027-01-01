// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Tandem';

  @override
  String get auth_checkEmailBack => 'Back to sign in';

  @override
  String get auth_checkEmailBody =>
      'If an account exists for this email, a reset link is on its way.';

  @override
  String get auth_checkEmailOpenLink => 'Continue with the simulated link';

  @override
  String get auth_checkEmailPrototypeNotice =>
      'This is a prototype. No email is sent.';

  @override
  String get auth_checkEmailResend => 'Send again';

  @override
  String get auth_checkEmailResent => 'We sent the link again.';

  @override
  String get auth_checkEmailTitle => 'Check your email';

  @override
  String get auth_confirmPasswordHint => 'Repeat the new password';

  @override
  String get auth_confirmPasswordLabel => 'Confirm password';

  @override
  String get auth_emailHint => 'you@example.com';

  @override
  String get auth_emailLabel => 'Email';

  @override
  String get auth_errorConsentRequired =>
      'Agree to the processing of your data to continue.';

  @override
  String get auth_errorEmailInvalid => 'Enter a valid email address.';

  @override
  String get auth_errorNameTooShort =>
      'Enter your full name (at least 2 characters).';

  @override
  String get auth_errorPasswordMismatch => 'The passwords do not match.';

  @override
  String get auth_errorPasswordRequired => 'Enter your password.';

  @override
  String get auth_errorPasswordTooShort => 'Use at least 8 characters.';

  @override
  String get auth_fullNameHint => 'Your full name';

  @override
  String get auth_fullNameLabel => 'Full name';

  @override
  String get auth_hidePassword => 'Hide password';

  @override
  String get auth_newPasswordAction => 'Save new password';

  @override
  String get auth_newPasswordDone =>
      'Your password was changed. Sign in with the new one.';

  @override
  String get auth_newPasswordLabel => 'New password';

  @override
  String get auth_newPasswordSubtitle => 'Use at least 8 characters.';

  @override
  String get auth_newPasswordTitle => 'Choose a new password';

  @override
  String get auth_passwordHintSignIn => 'Your password';

  @override
  String get auth_passwordHintSignUp => 'At least 8 characters';

  @override
  String get auth_passwordLabel => 'Password';

  @override
  String get auth_resetAction => 'Send reset link';

  @override
  String get auth_resetBack => 'Back to sign in';

  @override
  String get auth_resetBody =>
      'Enter your email and we will send you a link to choose a new password.';

  @override
  String get auth_resetLinkInvalidAction => 'Request a new link';

  @override
  String get auth_resetLinkInvalidBody =>
      'This link is invalid or has expired. Request a new one.';

  @override
  String get auth_resetLinkInvalidTitle => 'Link not valid';

  @override
  String get auth_resetTitle => 'Reset your password';

  @override
  String get auth_showPassword => 'Show password';

  @override
  String get auth_signInAction => 'Sign in';

  @override
  String get auth_signInForgot => 'Forgot your password?';

  @override
  String get auth_signInNoAccount => 'No account yet? Create one';

  @override
  String get auth_signInSubtitle => 'Sign in to see what is due next.';

  @override
  String get auth_signInTitle => 'Welcome back';

  @override
  String get auth_signUpAction => 'Create account';

  @override
  String get auth_signUpHaveAccount => 'Already have an account? Sign in';

  @override
  String get auth_signUpPrivacyLink => 'Privacy';

  @override
  String get auth_signUpSubtitle =>
      'Use your real name so teammates know who you are.';

  @override
  String get auth_signUpTitle => 'Create your account';

  @override
  String common_appIconLabel(String appName) {
    return '$appName logo';
  }

  @override
  String get common_back => 'Back';

  @override
  String get common_cancel => 'Cancel';

  @override
  String get common_close => 'Close';

  @override
  String get common_continue => 'Continue';

  @override
  String get common_copy => 'Copy';

  @override
  String get common_couldNotSave =>
      'Could not save. Check your connection and try again.';

  @override
  String get common_done => 'Done';

  @override
  String get common_getStarted => 'Get started';

  @override
  String get common_loadFailed => 'Could not load the data.';

  @override
  String get common_loading => 'Loading';

  @override
  String get common_monthsShort =>
      'Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec';

  @override
  String get common_navHome => 'Home';

  @override
  String get common_navProgress => 'Progress';

  @override
  String get common_navTasks => 'Tasks';

  @override
  String get common_navTeam => 'Team';

  @override
  String get common_offlineBanner =>
      'No connection. You can read the tasks already loaded. Editing needs a connection.';

  @override
  String get common_retry => 'Try again';

  @override
  String get common_save => 'Save';

  @override
  String get common_skip => 'Skip';

  @override
  String get common_tagline => 'Who does what, by when.';

  @override
  String get common_weekdaysShort => 'Mon|Tue|Wed|Thu|Fri|Sat|Sun';

  @override
  String get dashboard_addTask => 'Add a task';

  @override
  String dashboard_doneCount(int done, int total) {
    return '$done of $total tasks done';
  }

  @override
  String get dashboard_dueNext => 'Due next';

  @override
  String get dashboard_inviteTeammates => 'Invite your teammates';

  @override
  String get dashboard_newTeamBody =>
      'Add three tasks and invite your teammates. It takes about two minutes.';

  @override
  String get dashboard_newTeamStepAddTasks => 'Add three tasks';

  @override
  String get dashboard_newTeamStepCreate => 'Create the team';

  @override
  String get dashboard_newTeamStepInvite => 'Invite your teammates';

  @override
  String get dashboard_newTeamTitle => 'Your team is ready';

  @override
  String get dashboard_nothingDueYet => 'Nothing due yet';

  @override
  String dashboard_openCount(int count) {
    return '$count open';
  }

  @override
  String dashboard_overdueCount(int count) {
    return '$count overdue';
  }

  @override
  String dashboard_percent(int percent) {
    return '$percent%';
  }

  @override
  String get dashboard_seeAll => 'See all';

  @override
  String dashboard_stillOpen(int count) {
    return '$count still open';
  }

  @override
  String get dashboard_switchTeam => 'Switch team';

  @override
  String get dashboard_whoHasWhat => 'Who has what';

  @override
  String get errors_emailTaken => 'This email is already used.';

  @override
  String get errors_forbidden => 'You are not allowed to do this.';

  @override
  String get errors_invalidCredentials =>
      'The email or password is not right. Try again, or reset your password.';

  @override
  String get errors_lastAdmin =>
      'Make another member an Admin before you leave.';

  @override
  String get errors_network =>
      'No connection. Check your network and try again.';

  @override
  String get errors_notAssignee => 'Only the assignee can change this task.';

  @override
  String get errors_planRequired => 'This is part of a paid plan.';

  @override
  String get errors_taskConflict =>
      'Someone changed this task first. It has been refreshed.';

  @override
  String get errors_taskNotFound => 'This task no longer exists.';

  @override
  String get errors_unauthenticated => 'Sign in to continue.';

  @override
  String get errors_unknown => 'Something went wrong. Try again.';

  @override
  String get errors_validation => 'Check the information and try again.';

  @override
  String notifications_alertsDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get notifications_alertsEmptyBody =>
      'New assignments, reminders and overdue notices will appear here.';

  @override
  String get notifications_alertsEmptyTitle => 'You are all caught up';

  @override
  String notifications_alertsHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String get notifications_alertsJustNow => 'Just now';

  @override
  String get notifications_alertsMarkAllRead => 'Mark all as read';

  @override
  String notifications_alertsMemberJoined(String actor, String team) {
    return '$actor joined $team.';
  }

  @override
  String notifications_alertsMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String get notifications_alertsNew => 'New';

  @override
  String get notifications_alertsRead => 'Read';

  @override
  String get notifications_alertsSectionEarlier => 'Earlier';

  @override
  String get notifications_alertsSectionToday => 'Today';

  @override
  String get notifications_alertsSomeone => 'Someone';

  @override
  String notifications_alertsTaskAssigned(String actor, String team) {
    return '$actor assigned you a task in $team.';
  }

  @override
  String notifications_alertsTaskCompleted(String actor, String team) {
    return '$actor completed a task in $team.';
  }

  @override
  String notifications_alertsTaskOverdue(String team) {
    return 'A task in $team is overdue.';
  }

  @override
  String get errors_memberHasOpenTasks =>
      'There are still open tasks to reassign. Do that first, then try again.';

  @override
  String get errors_conflict =>
      'A team rule prevents this change. Refresh and try again.';

  @override
  String get settings_deleteAccountDone => 'Your account has been deleted.';

  @override
  String notifications_alertsTaskReminder(String team) {
    return 'A task in $team is due soon.';
  }

  @override
  String get notifications_alertsTitle => 'Alerts';

  @override
  String get notifications_alertsUnknownTeam => 'your team';

  @override
  String get notifications_alertsUnread => 'Unread';

  @override
  String notifications_alertsWeeklySummary(String team) {
    return 'Your weekly summary for $team is ready.';
  }

  @override
  String get notifications_allowAction => 'Allow reminders';

  @override
  String notifications_allowBody(String appName) {
    return '$appName tells you when a task is assigned to you and before a deadline. You can change this in settings.';
  }

  @override
  String get notifications_allowNotNow => 'Not now';

  @override
  String get notifications_allowTitle => 'Allow reminders?';

  @override
  String get onboarding_body1 =>
      'One owner and one date for every task, in plain view of the team.';

  @override
  String get onboarding_body2 =>
      'The dashboard shows what is done, what is late and who has what.';

  @override
  String get onboarding_body3 =>
      'One reminder per task reaches you before the deadline, not after.';

  @override
  String onboarding_step(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onboarding_title1 => 'Everyone sees who owns what';

  @override
  String get onboarding_title2 => 'Progress at a glance';

  @override
  String get onboarding_title3 => 'Reminded before it is due';

  @override
  String get progress_allTasks => 'All tasks';

  @override
  String get progress_byPerson => 'By person';

  @override
  String progress_doneCount(int count) {
    return '$count done';
  }

  @override
  String progress_inProgressCount(int count) {
    return '$count in progress';
  }

  @override
  String progress_ofTasksDone(int total) {
    return 'of $total tasks done';
  }

  @override
  String get progress_thisWeek => 'This week';

  @override
  String get progress_title => 'Progress';

  @override
  String progress_todoCount(int count) {
    return '$count to do';
  }

  @override
  String get settings_assignedToMe => 'Assigned to me';

  @override
  String get settings_changePassword => 'Change password';

  @override
  String get settings_defaultReminder => 'Default reminder';

  @override
  String get settings_deleteAccount => 'Delete account';

  @override
  String get settings_deleteAccountBody =>
      'Your account and personal data will be deleted. Demo accounts stay in memory in this preview.';

  @override
  String get settings_deleteAccountConfirm => 'Delete account';

  @override
  String get settings_deleteAccountKeep => 'Keep account';

  @override
  String get settings_deleteAccountTitle => 'Delete your account?';

  @override
  String get settings_editProfileTitle => 'Edit profile';

  @override
  String get settings_email => 'Email';

  @override
  String get settings_emailInvalid => 'Enter a valid email address.';

  @override
  String get settings_feedbackAbout => 'What is it about?';

  @override
  String get settings_feedbackEmpty => 'Write a few words first.';

  @override
  String get settings_feedbackHint => 'Describe it in a few words';

  @override
  String get settings_feedbackIntro =>
      'Tell us what would help your team. We tell you when it is built.';

  @override
  String get settings_feedbackMessage => 'Your message';

  @override
  String get settings_feedbackSend => 'Send feedback';

  @override
  String get settings_feedbackThanks => 'Thank you. We have your message.';

  @override
  String get settings_feedbackTitle => 'Feedback';

  @override
  String get settings_fullName => 'Full name';

  @override
  String get settings_kindIdea => 'An idea';

  @override
  String get settings_kindOther => 'Something else';

  @override
  String get settings_kindProblem => 'A problem';

  @override
  String get settings_languageArabicSub => 'Arabic, right to left';

  @override
  String get settings_languageEnglishSub => 'English';

  @override
  String get settings_languageFrenchSub => 'French';

  @override
  String get settings_languageLabel => 'Language';

  @override
  String get settings_languageNote =>
      'Arabic switches every screen to a right-to-left layout.';

  @override
  String get settings_languageTitle => 'Language';

  @override
  String get settings_nameRequired => 'Enter your name.';

  @override
  String get settings_notificationsSection => 'Notifications';

  @override
  String get settings_overdueAlerts => 'Overdue alerts';

  @override
  String get settings_policyDelete =>
      'You can ask us to delete your account and data at any time.';

  @override
  String get settings_policyPush =>
      'Push notifications carry generic text, never a task title.';

  @override
  String get settings_policyServer =>
      'The data is stored on a server in Algeria.';

  @override
  String get settings_policyStored =>
      'Data we store: your name, your email, your team membership and your tasks.';

  @override
  String get settings_privacyAgree => 'Agree and continue';

  @override
  String get settings_privacyConsent =>
      'I agree to the processing of my personal data';

  @override
  String settings_privacyIntro(String appName) {
    return '$appName keeps only what it needs: your name, your email and the tasks in your teams.';
  }

  @override
  String get settings_privacyPolicyTitle => 'Privacy policy';

  @override
  String get settings_privacyReadPolicy => 'Read the full privacy policy';

  @override
  String get settings_privacyStorage =>
      'Your data is stored on a server in Algeria. Notifications never show task text. You can ask us to delete your account and data at any time.';

  @override
  String get settings_privacyTitle => 'Privacy and your data';

  @override
  String get settings_profileSaved => 'Profile saved.';

  @override
  String get settings_profileSettingsTitle => 'Profile and settings';

  @override
  String get settings_remindersBeforeDeadlines => 'Reminders before deadlines';

  @override
  String get settings_saveChanges => 'Save changes';

  @override
  String get settings_signOut => 'Sign out';

  @override
  String get settings_signOutBody =>
      'You will need your email and password to come back.';

  @override
  String settings_signOutTitle(String appName) {
    return 'Sign out of $appName?';
  }

  @override
  String get settings_staySignedIn => 'Stay signed in';

  @override
  String get settings_usePhoneLanguage => 'Use the phone language';

  @override
  String get tasks_assignTo => 'Assign to';

  @override
  String get tasks_assigneeRequired =>
      'Choose who is responsible. A task cannot be saved without an assignee.';

  @override
  String get tasks_backToTasks => 'Back to tasks';

  @override
  String get tasks_boardTitle => 'Board';

  @override
  String get tasks_cannotMoveCard => 'Only the assignee can move this card.';

  @override
  String get tasks_changeStatus => 'Change status';

  @override
  String get tasks_chooseDate => 'Choose a date';

  @override
  String get tasks_createAction => 'Create task';

  @override
  String tasks_createdByOn(String name, String date) {
    return 'Created by $name on $date.';
  }

  @override
  String tasks_dateSelected(String date) {
    return 'Selected: $date';
  }

  @override
  String get tasks_deadlineLabel => 'Deadline';

  @override
  String get tasks_deleteAction => 'Delete task';

  @override
  String tasks_deleteBody(String title) {
    return '$title will be removed for everyone in the team.';
  }

  @override
  String get tasks_deleteKeep => 'Keep task';

  @override
  String get tasks_deleteTitle => 'Delete this task?';

  @override
  String tasks_doneBody(String name, int done, int total) {
    return 'Thank you, $name. The team is at $done of $total tasks.';
  }

  @override
  String get tasks_doneLabel => 'Done';

  @override
  String tasks_doneTitle(String title) {
    return '$title is done';
  }

  @override
  String get tasks_dueLabel => 'Due';

  @override
  String get tasks_dueTomorrowTag => 'Due tomorrow';

  @override
  String get tasks_editAction => 'Edit task';

  @override
  String get tasks_editTitle => 'Edit task';

  @override
  String get tasks_emptyBodyCreator =>
      'Tasks you own appear here with a date. Add one, or ask a teammate to assign you one.';

  @override
  String get tasks_emptyBodyMember =>
      'Tasks you own appear here with a date. Ask a Manager or an Admin to assign you one.';

  @override
  String get tasks_emptyTitle => 'Nothing assigned to you';

  @override
  String get tasks_filterEveryone => 'Everyone';

  @override
  String get tasks_filterMine => 'Mine';

  @override
  String get tasks_labelDueTomorrow => 'due tomorrow';

  @override
  String get tasks_labelOverdue => 'overdue';

  @override
  String get tasks_loading => 'Loading tasks';

  @override
  String get tasks_memberBanner =>
      'You can update your own tasks. Only Managers and Admins add or assign tasks.';

  @override
  String get tasks_monthsFull =>
      'January|February|March|April|May|June|July|August|September|October|November|December';

  @override
  String get tasks_newTask => 'New task';

  @override
  String get tasks_noMembers => 'No teammates found in this team.';

  @override
  String get tasks_notesHint => 'Add notes or a link (optional)';

  @override
  String get tasks_notesLabel => 'Notes';

  @override
  String tasks_onlyOwnerCanChange(String name) {
    return 'Only $name can change the status of this task.';
  }

  @override
  String get tasks_overdueTag => 'Overdue';

  @override
  String tasks_ownerAssignedBy(String owner, String creator) {
    return '$owner, assigned by $creator';
  }

  @override
  String get tasks_ownerLabel => 'Owner';

  @override
  String tasks_ownerWithLabel(String name, String label) {
    return '$name, $label';
  }

  @override
  String get tasks_pickADate => 'Pick a date';

  @override
  String get tasks_presetToday => 'Today';

  @override
  String get tasks_presetTomorrow => 'Tomorrow';

  @override
  String tasks_progressCount(int done, int total) {
    return '$done of $total';
  }

  @override
  String get tasks_remindMe => 'Remind me';

  @override
  String get tasks_reminderLabel => 'Reminder';

  @override
  String tasks_reminderLine(String when) {
    return 'Reminder $when';
  }

  @override
  String get tasks_reminderOnTheDay => 'On the day';

  @override
  String get tasks_reminderOneDayBefore => '1 day before';

  @override
  String get tasks_reminderOneHourBefore => '1 hour before';

  @override
  String get tasks_saveChanges => 'Save changes';

  @override
  String get tasks_setDate => 'Set date';

  @override
  String get tasks_statusDone => 'Done';

  @override
  String get tasks_statusInProgress => 'In progress';

  @override
  String get tasks_statusLabel => 'Status';

  @override
  String get tasks_statusTodo => 'To do';

  @override
  String get tasks_teamProgress => 'Team progress';

  @override
  String get tasks_title => 'Tasks';

  @override
  String get tasks_titleHint => 'Draft survey questions';

  @override
  String get tasks_titleLabel => 'Title';

  @override
  String get tasks_titleRequired => 'Enter a task title.';

  @override
  String get tasks_commentsTitle => "Comments";

  @override
  String get tasks_commentsEmpty => "No comments yet. Start the conversation.";

  @override
  String get tasks_commentHint => "Write a comment…";

  @override
  String get tasks_commentSend => "Send";

  @override
  String get tasks_commentEdit => "Edit comment";

  @override
  String get tasks_commentDelete => "Delete comment";

  @override
  String get tasks_commentDeleteConfirm => "Delete this comment?";

  @override
  String get tasks_commentAdded => "Comment added.";

  @override
  String get tasks_commentFailed => "Could not update comments. Try again.";

  @override
  String get tasks_attachmentsTitle => "Attachments";

  @override
  String get tasks_attachmentsEmpty => "No files attached yet.";

  @override
  String get tasks_attachmentAdd => "Attach a file";

  @override
  String get tasks_attachmentUploading => "Uploading…";

  @override
  String get tasks_attachmentOpen => "Open file";

  @override
  String get tasks_attachmentDelete => "Delete file";

  @override
  String get tasks_attachmentDeleteConfirm => "Delete this attachment?";

  @override
  String get tasks_attachmentUploaded => "File uploaded.";

  @override
  String get tasks_attachmentFailed => "Could not update attachments. Try again.";

  @override
  String get tasks_attachmentTooLarge => "The file is larger than the 10 MB limit.";

  @override
  String get tasks_attachmentNoBytes => "The selected file could not be read.";

  @override
  String get tasks_undo => 'Undo';

  @override
  String get teams_alreadyMember => 'You are already in this team.';

  @override
  String get teams_changeRoleAction => 'Save role';

  @override
  String get teams_changeRoleSaved => 'Role updated';

  @override
  String get teams_changeRoleSelfNote =>
      'You are changing your own role. You may lose access to some actions.';

  @override
  String get teams_changeRoleTitle => 'Change role';

  @override
  String teams_changeRoleTitleNamed(String name) {
    return 'Role for $name';
  }

  @override
  String get teams_chooseNewAdminHint => 'Tap a member to make them an Admin.';

  @override
  String get teams_codeInvalid =>
      'This code is not valid. Check it and try again.';

  @override
  String get teams_createAction => 'Create team';

  @override
  String get teams_createModeLabel => 'Create a team';

  @override
  String get teams_errorNameInvalid =>
      'Enter a team name (1 to 80 characters).';

  @override
  String get teams_gateLoading => 'Loading your teams';

  @override
  String get teams_inviteAdminOnly => 'Only Admins can see the invite code.';

  @override
  String get teams_inviteBody =>
      'Share this code. Anyone who has it can join the team.';

  @override
  String get teams_inviteCodeLabel => 'Six-character code';

  @override
  String get teams_inviteCopied => 'Code copied';

  @override
  String get teams_inviteCopy => 'Copy code';

  @override
  String get teams_inviteCopyLink => 'Copy link';

  @override
  String get teams_inviteLinkCopied => 'Link copied';

  @override
  String get teams_inviteLinkLabel => 'Share link';

  @override
  String get teams_inviteNote =>
      'People who join start as Members. An Admin can change their role later.';

  @override
  String get teams_inviteShareLink => 'Share the link';

  @override
  String get teams_inviteTitle => 'Invite members';

  @override
  String get teams_joinAction => 'Join team';

  @override
  String get teams_joinBody => 'Enter the 6-character code you were given.';

  @override
  String get teams_joinCodeHint => 'For example QX47MP';

  @override
  String get teams_joinCodeLabel => 'Invite code';

  @override
  String get teams_joinLinkHint => 'Paste the link here';

  @override
  String get teams_joinLinkLabel => 'Invite link';

  @override
  String get teams_joinModeLabel => 'Join with a code';

  @override
  String get teams_joinOr => 'or';

  @override
  String get teams_joinSubtitle =>
      'Type the six-character code from your team, or paste the invite link.';

  @override
  String get teams_joinTitle => 'Join a team';

  @override
  String teams_joinedBody(String team, String role) {
    return 'You joined $team as $role.';
  }

  @override
  String get teams_joinedContinue => 'Continue';

  @override
  String teams_joinedHeading(String team) {
    return 'You joined $team';
  }

  @override
  String get teams_joinedMemberNote =>
      'You are a Member. Tasks assigned to you will appear in your list.';

  @override
  String get teams_joinedSeeTeam => 'See the team';

  @override
  String get teams_joinedTitle => 'You are in';

  @override
  String get teams_lastAdminAction => 'Make someone else an Admin';

  @override
  String get teams_lastAdminBody =>
      'Make another member an Admin first, then try again.';

  @override
  String get teams_lastAdminCaption => 'Only Admin';

  @override
  String get teams_lastAdminDismiss => 'Got it';

  @override
  String get teams_lastAdminTitle => 'A team needs at least one Admin';

  @override
  String get teams_memberGone =>
      'That person is no longer in the team. The list was refreshed.';

  @override
  String teams_membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count members',
      one: '1 member',
      zero: 'No members',
    );
    return '$_temp0';
  }

  @override
  String get teams_membersHeading => 'Members';

  @override
  String get teams_membersTitle => 'Team and roles';

  @override
  String get teams_notAllowed => 'You are not allowed to do this.';

  @override
  String get teams_purposeLabel => 'What is the team for?';

  @override
  String get teams_purposeOther => 'Other';

  @override
  String get teams_purposeSmallBusiness => 'Small business';

  @override
  String get teams_purposeStudentProject => 'Student project';

  @override
  String get teams_purposeVolunteerGroup => 'Volunteer group';

  @override
  String teams_removeBody(String name, String team) {
    return '$name will lose access to $team.';
  }

  @override
  String teams_removeBodyThisTeam(String name) {
    return '$name will lose access to this team.';
  }

  @override
  String get teams_removeConfirm => 'Remove member';

  @override
  String get teams_removeFromTeam => 'Remove from team';

  @override
  String get teams_removeKeep => 'Keep member';

  @override
  String get teams_removeKeepInTeam => 'Keep in team';

  @override
  String get teams_removeTasksKept =>
      'Tasks they own or are assigned to are not changed.';

  @override
  String get teams_removeTitle => 'Remove this member?';

  @override
  String teams_removeTitleNamed(String name) {
    return 'Remove $name from the team?';
  }

  @override
  String get teams_removed => 'Member removed';

  @override
  String get teams_roleAdmin => 'Admin';

  @override
  String get teams_roleAdminDescription =>
      'Manages members, roles and team settings.';

  @override
  String get teams_roleManager => 'Manager';

  @override
  String get teams_roleManagerDescription =>
      'Creates, assigns, edits and deletes tasks.';

  @override
  String get teams_roleMember => 'Member';

  @override
  String get teams_roleMemberDescription =>
      'Sees the team and updates their own tasks.';

  @override
  String get teams_rolesInfoAdminCan =>
      'Admins can do everything a Manager can, and also invite and remove members, change roles and edit the team.';

  @override
  String get teams_rolesInfoIntro =>
      'Every team keeps at least one Admin. Roles are checked on the server, not only hidden in the app.';

  @override
  String get teams_rolesInfoManagerCan =>
      'Managers can create tasks, assign them, edit them and delete them.';

  @override
  String get teams_rolesInfoMemberCan =>
      'Members can see the team and change the status of their own tasks.';

  @override
  String get teams_rolesInfoTitle => 'What each role can do';

  @override
  String get teams_settingsSave => 'Save changes';

  @override
  String get teams_settingsSaved => 'Team updated';

  @override
  String get teams_settingsTitle => 'Team settings';

  @override
  String get teams_setupAdminNote =>
      'You will be the Admin. Add people and set their roles next.';

  @override
  String get teams_setupBody =>
      'Create a team for your work, or join one with a code.';

  @override
  String get teams_setupSubtitle =>
      'Create a team, or join one with a code a teammate sent you.';

  @override
  String get teams_setupTitle => 'Set up your team';

  @override
  String get teams_switcherAddTeam => 'Create or join a team';

  @override
  String get teams_switcherCurrent => 'Current team';

  @override
  String teams_switcherRowDetail(String role, String members) {
    return '$role, $members';
  }

  @override
  String get teams_switcherTitle => 'Your teams';

  @override
  String get teams_teamNameHint => 'For example, Studio 4 Capstone';

  @override
  String get teams_teamNameLabel => 'Team name';

  @override
  String get teams_youBadge => 'You';

  @override
  String get settings_currentPasswordLabel => 'Current password';

  @override
  String get settings_currentPasswordWrong =>
      'This is not your current password.';

  @override
  String get settings_newPasswordSame =>
      'Choose a password different from the current one.';

  @override
  String get settings_changePasswordDone => 'Your password has been changed.';

  @override
  String get auth_checkEmailHint =>
      'It can take a minute. Check your spam folder, then open the link on this phone.';
}
