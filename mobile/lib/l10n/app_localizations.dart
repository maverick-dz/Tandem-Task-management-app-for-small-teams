import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Tandem'**
  String get appName;

  /// No description provided for @auth_checkEmailBack.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get auth_checkEmailBack;

  /// No description provided for @auth_checkEmailBody.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for this email, a reset link is on its way.'**
  String get auth_checkEmailBody;

  /// No description provided for @auth_checkEmailOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Continue with the simulated link'**
  String get auth_checkEmailOpenLink;

  /// No description provided for @auth_checkEmailPrototypeNotice.
  ///
  /// In en, this message translates to:
  /// **'This is a prototype. No email is sent.'**
  String get auth_checkEmailPrototypeNotice;

  /// No description provided for @auth_checkEmailResend.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get auth_checkEmailResend;

  /// No description provided for @auth_checkEmailResent.
  ///
  /// In en, this message translates to:
  /// **'We sent the link again.'**
  String get auth_checkEmailResent;

  /// No description provided for @auth_checkEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get auth_checkEmailTitle;

  /// No description provided for @auth_confirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Repeat the new password'**
  String get auth_confirmPasswordHint;

  /// No description provided for @auth_confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get auth_confirmPasswordLabel;

  /// No description provided for @auth_emailHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get auth_emailHint;

  /// No description provided for @auth_emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get auth_emailLabel;

  /// No description provided for @auth_errorConsentRequired.
  ///
  /// In en, this message translates to:
  /// **'Agree to the processing of your data to continue.'**
  String get auth_errorConsentRequired;

  /// No description provided for @auth_errorEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get auth_errorEmailInvalid;

  /// No description provided for @auth_errorNameTooShort.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name (at least 2 characters).'**
  String get auth_errorNameTooShort;

  /// No description provided for @auth_errorPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get auth_errorPasswordMismatch;

  /// No description provided for @auth_errorPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get auth_errorPasswordRequired;

  /// No description provided for @auth_errorPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get auth_errorPasswordTooShort;

  /// No description provided for @auth_fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your full name'**
  String get auth_fullNameHint;

  /// No description provided for @auth_fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get auth_fullNameLabel;

  /// No description provided for @auth_hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get auth_hidePassword;

  /// No description provided for @auth_newPasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get auth_newPasswordAction;

  /// No description provided for @auth_newPasswordDone.
  ///
  /// In en, this message translates to:
  /// **'Your password was changed. Sign in with the new one.'**
  String get auth_newPasswordDone;

  /// No description provided for @auth_newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get auth_newPasswordLabel;

  /// No description provided for @auth_newPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get auth_newPasswordSubtitle;

  /// No description provided for @auth_newPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get auth_newPasswordTitle;

  /// No description provided for @auth_passwordHintSignIn.
  ///
  /// In en, this message translates to:
  /// **'Your password'**
  String get auth_passwordHintSignIn;

  /// No description provided for @auth_passwordHintSignUp.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get auth_passwordHintSignUp;

  /// No description provided for @auth_passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get auth_passwordLabel;

  /// No description provided for @auth_resetAction.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get auth_resetAction;

  /// No description provided for @auth_resetBack.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get auth_resetBack;

  /// No description provided for @auth_resetBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we will send you a link to choose a new password.'**
  String get auth_resetBody;

  /// No description provided for @auth_resetLinkInvalidAction.
  ///
  /// In en, this message translates to:
  /// **'Request a new link'**
  String get auth_resetLinkInvalidAction;

  /// No description provided for @auth_resetLinkInvalidBody.
  ///
  /// In en, this message translates to:
  /// **'This link is invalid or has expired. Request a new one.'**
  String get auth_resetLinkInvalidBody;

  /// No description provided for @auth_resetLinkInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'Link not valid'**
  String get auth_resetLinkInvalidTitle;

  /// No description provided for @auth_resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get auth_resetTitle;

  /// No description provided for @auth_showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get auth_showPassword;

  /// No description provided for @auth_signInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get auth_signInAction;

  /// No description provided for @auth_signInForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get auth_signInForgot;

  /// No description provided for @auth_signInNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account yet? Create one'**
  String get auth_signInNoAccount;

  /// No description provided for @auth_signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see what is due next.'**
  String get auth_signInSubtitle;

  /// No description provided for @auth_signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get auth_signInTitle;

  /// No description provided for @auth_signUpAction.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get auth_signUpAction;

  /// No description provided for @auth_signUpHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get auth_signUpHaveAccount;

  /// No description provided for @auth_signUpPrivacyLink.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get auth_signUpPrivacyLink;

  /// No description provided for @auth_signUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your real name so teammates know who you are.'**
  String get auth_signUpSubtitle;

  /// No description provided for @auth_signUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get auth_signUpTitle;

  /// No description provided for @common_appIconLabel.
  ///
  /// In en, this message translates to:
  /// **'{appName} logo'**
  String common_appIconLabel(String appName);

  /// No description provided for @common_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get common_back;

  /// No description provided for @common_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get common_cancel;

  /// No description provided for @common_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get common_close;

  /// No description provided for @common_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get common_continue;

  /// No description provided for @common_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get common_copy;

  /// No description provided for @common_couldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Check your connection and try again.'**
  String get common_couldNotSave;

  /// No description provided for @common_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get common_done;

  /// No description provided for @common_getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get common_getStarted;

  /// No description provided for @common_loadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the data.'**
  String get common_loadFailed;

  /// No description provided for @common_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get common_loading;

  /// No description provided for @common_monthsShort.
  ///
  /// In en, this message translates to:
  /// **'Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec'**
  String get common_monthsShort;

  /// No description provided for @common_navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get common_navHome;

  /// No description provided for @common_navProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get common_navProgress;

  /// No description provided for @common_navTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get common_navTasks;

  /// No description provided for @common_navTeam.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get common_navTeam;

  /// No description provided for @common_offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'No connection. You can read the tasks already loaded. Editing needs a connection.'**
  String get common_offlineBanner;

  /// No description provided for @common_retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get common_retry;

  /// No description provided for @common_save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get common_save;

  /// No description provided for @common_skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get common_skip;

  /// No description provided for @common_tagline.
  ///
  /// In en, this message translates to:
  /// **'Who does what, by when.'**
  String get common_tagline;

  /// No description provided for @common_weekdaysShort.
  ///
  /// In en, this message translates to:
  /// **'Mon|Tue|Wed|Thu|Fri|Sat|Sun'**
  String get common_weekdaysShort;

  /// No description provided for @dashboard_addTask.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get dashboard_addTask;

  /// No description provided for @dashboard_doneCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} tasks done'**
  String dashboard_doneCount(int done, int total);

  /// No description provided for @dashboard_dueNext.
  ///
  /// In en, this message translates to:
  /// **'Due next'**
  String get dashboard_dueNext;

  /// No description provided for @dashboard_inviteTeammates.
  ///
  /// In en, this message translates to:
  /// **'Invite your teammates'**
  String get dashboard_inviteTeammates;

  /// No description provided for @dashboard_newTeamBody.
  ///
  /// In en, this message translates to:
  /// **'Add three tasks and invite your teammates. It takes about two minutes.'**
  String get dashboard_newTeamBody;

  /// No description provided for @dashboard_newTeamStepAddTasks.
  ///
  /// In en, this message translates to:
  /// **'Add three tasks'**
  String get dashboard_newTeamStepAddTasks;

  /// No description provided for @dashboard_newTeamStepCreate.
  ///
  /// In en, this message translates to:
  /// **'Create the team'**
  String get dashboard_newTeamStepCreate;

  /// No description provided for @dashboard_newTeamStepInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite your teammates'**
  String get dashboard_newTeamStepInvite;

  /// No description provided for @dashboard_newTeamTitle.
  ///
  /// In en, this message translates to:
  /// **'Your team is ready'**
  String get dashboard_newTeamTitle;

  /// No description provided for @dashboard_nothingDueYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing due yet'**
  String get dashboard_nothingDueYet;

  /// No description provided for @dashboard_openCount.
  ///
  /// In en, this message translates to:
  /// **'{count} open'**
  String dashboard_openCount(int count);

  /// No description provided for @dashboard_overdueCount.
  ///
  /// In en, this message translates to:
  /// **'{count} overdue'**
  String dashboard_overdueCount(int count);

  /// No description provided for @dashboard_percent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String dashboard_percent(int percent);

  /// No description provided for @dashboard_seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get dashboard_seeAll;

  /// No description provided for @dashboard_stillOpen.
  ///
  /// In en, this message translates to:
  /// **'{count} still open'**
  String dashboard_stillOpen(int count);

  /// No description provided for @dashboard_switchTeam.
  ///
  /// In en, this message translates to:
  /// **'Switch team'**
  String get dashboard_switchTeam;

  /// No description provided for @dashboard_whoHasWhat.
  ///
  /// In en, this message translates to:
  /// **'Who has what'**
  String get dashboard_whoHasWhat;

  /// No description provided for @errors_emailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email is already used.'**
  String get errors_emailTaken;

  /// No description provided for @errors_forbidden.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to do this.'**
  String get errors_forbidden;

  /// No description provided for @errors_invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'The email or password is not right. Try again, or reset your password.'**
  String get errors_invalidCredentials;

  /// No description provided for @errors_lastAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make another member an Admin before you leave.'**
  String get errors_lastAdmin;

  /// No description provided for @errors_network.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your network and try again.'**
  String get errors_network;

  /// No description provided for @errors_notAssignee.
  ///
  /// In en, this message translates to:
  /// **'Only the assignee can change this task.'**
  String get errors_notAssignee;

  /// No description provided for @errors_planRequired.
  ///
  /// In en, this message translates to:
  /// **'This is part of a paid plan.'**
  String get errors_planRequired;

  /// No description provided for @errors_taskConflict.
  ///
  /// In en, this message translates to:
  /// **'Someone changed this task first. It has been refreshed.'**
  String get errors_taskConflict;

  /// No description provided for @errors_taskNotFound.
  ///
  /// In en, this message translates to:
  /// **'This task no longer exists.'**
  String get errors_taskNotFound;

  /// No description provided for @errors_unauthenticated.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue.'**
  String get errors_unauthenticated;

  /// No description provided for @errors_unknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errors_unknown;

  /// No description provided for @errors_validation.
  ///
  /// In en, this message translates to:
  /// **'Check the information and try again.'**
  String get errors_validation;

  /// No description provided for @notifications_alertsDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day ago} other{{count} days ago}}'**
  String notifications_alertsDaysAgo(int count);

  /// No description provided for @notifications_alertsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'New assignments, reminders and overdue notices will appear here.'**
  String get notifications_alertsEmptyBody;

  /// No description provided for @notifications_alertsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'You are all caught up'**
  String get notifications_alertsEmptyTitle;

  /// No description provided for @notifications_alertsHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 hour ago} other{{count} hours ago}}'**
  String notifications_alertsHoursAgo(int count);

  /// No description provided for @notifications_alertsJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get notifications_alertsJustNow;

  /// No description provided for @notifications_alertsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notifications_alertsMarkAllRead;

  /// No description provided for @notifications_alertsMemberJoined.
  ///
  /// In en, this message translates to:
  /// **'{actor} joined {team}.'**
  String notifications_alertsMemberJoined(String actor, String team);

  /// No description provided for @notifications_alertsMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 minute ago} other{{count} minutes ago}}'**
  String notifications_alertsMinutesAgo(int count);

  /// No description provided for @notifications_alertsNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get notifications_alertsNew;

  /// No description provided for @notifications_alertsRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get notifications_alertsRead;

  /// No description provided for @notifications_alertsSectionEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get notifications_alertsSectionEarlier;

  /// No description provided for @notifications_alertsSectionToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get notifications_alertsSectionToday;

  /// No description provided for @notifications_alertsSomeone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get notifications_alertsSomeone;

  /// No description provided for @notifications_alertsTaskAssigned.
  ///
  /// In en, this message translates to:
  /// **'{actor} assigned you a task in {team}.'**
  String notifications_alertsTaskAssigned(String actor, String team);

  /// No description provided for @notifications_alertsTaskCompleted.
  ///
  /// In en, this message translates to:
  /// **'{actor} completed a task in {team}.'**
  String notifications_alertsTaskCompleted(String actor, String team);

  /// No description provided for @notifications_alertsTaskOverdue.
  ///
  /// In en, this message translates to:
  /// **'A task in {team} is overdue.'**
  String notifications_alertsTaskOverdue(String team);

  /// No description provided for @errors_memberHasOpenTasks.
  ///
  /// In en, this message translates to:
  /// **'There are still open tasks to reassign. Do that first, then try again.'**
  String get errors_memberHasOpenTasks;

  /// No description provided for @errors_conflict.
  ///
  /// In en, this message translates to:
  /// **'A team rule prevents this change. Refresh and try again.'**
  String get errors_conflict;

  /// No description provided for @settings_deleteAccountDone.
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted.'**
  String get settings_deleteAccountDone;

  /// No description provided for @notifications_alertsTaskReminder.
  ///
  /// In en, this message translates to:
  /// **'A task in {team} is due soon.'**
  String notifications_alertsTaskReminder(String team);

  /// No description provided for @notifications_alertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get notifications_alertsTitle;

  /// No description provided for @notifications_alertsUnknownTeam.
  ///
  /// In en, this message translates to:
  /// **'your team'**
  String get notifications_alertsUnknownTeam;

  /// No description provided for @notifications_alertsUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get notifications_alertsUnread;

  /// No description provided for @notifications_alertsWeeklySummary.
  ///
  /// In en, this message translates to:
  /// **'Your weekly summary for {team} is ready.'**
  String notifications_alertsWeeklySummary(String team);

  /// No description provided for @notifications_allowAction.
  ///
  /// In en, this message translates to:
  /// **'Allow reminders'**
  String get notifications_allowAction;

  /// No description provided for @notifications_allowBody.
  ///
  /// In en, this message translates to:
  /// **'{appName} tells you when a task is assigned to you and before a deadline. You can change this in settings.'**
  String notifications_allowBody(String appName);

  /// No description provided for @notifications_allowNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notifications_allowNotNow;

  /// No description provided for @notifications_allowTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow reminders?'**
  String get notifications_allowTitle;

  /// No description provided for @onboarding_body1.
  ///
  /// In en, this message translates to:
  /// **'One owner and one date for every task, in plain view of the team.'**
  String get onboarding_body1;

  /// No description provided for @onboarding_body2.
  ///
  /// In en, this message translates to:
  /// **'The dashboard shows what is done, what is late and who has what.'**
  String get onboarding_body2;

  /// No description provided for @onboarding_body3.
  ///
  /// In en, this message translates to:
  /// **'One reminder per task reaches you before the deadline, not after.'**
  String get onboarding_body3;

  /// No description provided for @onboarding_step.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboarding_step(int current, int total);

  /// No description provided for @onboarding_title1.
  ///
  /// In en, this message translates to:
  /// **'Everyone sees who owns what'**
  String get onboarding_title1;

  /// No description provided for @onboarding_title2.
  ///
  /// In en, this message translates to:
  /// **'Progress at a glance'**
  String get onboarding_title2;

  /// No description provided for @onboarding_title3.
  ///
  /// In en, this message translates to:
  /// **'Reminded before it is due'**
  String get onboarding_title3;

  /// No description provided for @progress_allTasks.
  ///
  /// In en, this message translates to:
  /// **'All tasks'**
  String get progress_allTasks;

  /// No description provided for @progress_byPerson.
  ///
  /// In en, this message translates to:
  /// **'By person'**
  String get progress_byPerson;

  /// No description provided for @progress_doneCount.
  ///
  /// In en, this message translates to:
  /// **'{count} done'**
  String progress_doneCount(int count);

  /// No description provided for @progress_inProgressCount.
  ///
  /// In en, this message translates to:
  /// **'{count} in progress'**
  String progress_inProgressCount(int count);

  /// No description provided for @progress_ofTasksDone.
  ///
  /// In en, this message translates to:
  /// **'of {total} tasks done'**
  String progress_ofTasksDone(int total);

  /// No description provided for @progress_thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get progress_thisWeek;

  /// No description provided for @progress_title.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress_title;

  /// No description provided for @progress_todoCount.
  ///
  /// In en, this message translates to:
  /// **'{count} to do'**
  String progress_todoCount(int count);

  /// No description provided for @settings_assignedToMe.
  ///
  /// In en, this message translates to:
  /// **'Assigned to me'**
  String get settings_assignedToMe;

  /// No description provided for @settings_changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get settings_changePassword;

  /// No description provided for @settings_defaultReminder.
  ///
  /// In en, this message translates to:
  /// **'Default reminder'**
  String get settings_defaultReminder;

  /// No description provided for @settings_deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settings_deleteAccount;

  /// No description provided for @settings_deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Your account and personal data will be deleted. Demo accounts stay in memory in this preview.'**
  String get settings_deleteAccountBody;

  /// No description provided for @settings_deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settings_deleteAccountConfirm;

  /// No description provided for @settings_deleteAccountKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep account'**
  String get settings_deleteAccountKeep;

  /// No description provided for @settings_deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get settings_deleteAccountTitle;

  /// No description provided for @settings_editProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get settings_editProfileTitle;

  /// No description provided for @settings_email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get settings_email;

  /// No description provided for @settings_emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get settings_emailInvalid;

  /// No description provided for @settings_feedbackAbout.
  ///
  /// In en, this message translates to:
  /// **'What is it about?'**
  String get settings_feedbackAbout;

  /// No description provided for @settings_feedbackEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write a few words first.'**
  String get settings_feedbackEmpty;

  /// No description provided for @settings_feedbackHint.
  ///
  /// In en, this message translates to:
  /// **'Describe it in a few words'**
  String get settings_feedbackHint;

  /// No description provided for @settings_feedbackIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us what would help your team. We tell you when it is built.'**
  String get settings_feedbackIntro;

  /// No description provided for @settings_feedbackMessage.
  ///
  /// In en, this message translates to:
  /// **'Your message'**
  String get settings_feedbackMessage;

  /// No description provided for @settings_feedbackSend.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get settings_feedbackSend;

  /// No description provided for @settings_feedbackThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you. We have your message.'**
  String get settings_feedbackThanks;

  /// No description provided for @settings_feedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get settings_feedbackTitle;

  /// No description provided for @settings_fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get settings_fullName;

  /// No description provided for @settings_kindIdea.
  ///
  /// In en, this message translates to:
  /// **'An idea'**
  String get settings_kindIdea;

  /// No description provided for @settings_kindOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get settings_kindOther;

  /// No description provided for @settings_kindProblem.
  ///
  /// In en, this message translates to:
  /// **'A problem'**
  String get settings_kindProblem;

  /// No description provided for @settings_languageArabicSub.
  ///
  /// In en, this message translates to:
  /// **'Arabic, right to left'**
  String get settings_languageArabicSub;

  /// No description provided for @settings_languageEnglishSub.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settings_languageEnglishSub;

  /// No description provided for @settings_languageFrenchSub.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get settings_languageFrenchSub;

  /// No description provided for @settings_languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_languageLabel;

  /// No description provided for @settings_languageNote.
  ///
  /// In en, this message translates to:
  /// **'Arabic switches every screen to a right-to-left layout.'**
  String get settings_languageNote;

  /// No description provided for @settings_languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_languageTitle;

  /// No description provided for @settings_nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get settings_nameRequired;

  /// No description provided for @settings_notificationsSection.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settings_notificationsSection;

  /// No description provided for @settings_overdueAlerts.
  ///
  /// In en, this message translates to:
  /// **'Overdue alerts'**
  String get settings_overdueAlerts;

  /// No description provided for @settings_policyDelete.
  ///
  /// In en, this message translates to:
  /// **'You can ask us to delete your account and data at any time.'**
  String get settings_policyDelete;

  /// No description provided for @settings_policyPush.
  ///
  /// In en, this message translates to:
  /// **'Push notifications carry generic text, never a task title.'**
  String get settings_policyPush;

  /// No description provided for @settings_policyServer.
  ///
  /// In en, this message translates to:
  /// **'The data is stored on a server in Algeria.'**
  String get settings_policyServer;

  /// No description provided for @settings_policyStored.
  ///
  /// In en, this message translates to:
  /// **'Data we store: your name, your email, your team membership and your tasks.'**
  String get settings_policyStored;

  /// No description provided for @settings_privacyAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree and continue'**
  String get settings_privacyAgree;

  /// No description provided for @settings_privacyConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to the processing of my personal data'**
  String get settings_privacyConsent;

  /// No description provided for @settings_privacyIntro.
  ///
  /// In en, this message translates to:
  /// **'{appName} keeps only what it needs: your name, your email and the tasks in your teams.'**
  String settings_privacyIntro(String appName);

  /// No description provided for @settings_privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settings_privacyPolicyTitle;

  /// No description provided for @settings_privacyReadPolicy.
  ///
  /// In en, this message translates to:
  /// **'Read the full privacy policy'**
  String get settings_privacyReadPolicy;

  /// No description provided for @settings_privacyStorage.
  ///
  /// In en, this message translates to:
  /// **'Your data is stored on a server in Algeria. Notifications never show task text. You can ask us to delete your account and data at any time.'**
  String get settings_privacyStorage;

  /// No description provided for @settings_privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy and your data'**
  String get settings_privacyTitle;

  /// No description provided for @settings_profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get settings_profileSaved;

  /// No description provided for @settings_profileSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile and settings'**
  String get settings_profileSettingsTitle;

  /// No description provided for @settings_remindersBeforeDeadlines.
  ///
  /// In en, this message translates to:
  /// **'Reminders before deadlines'**
  String get settings_remindersBeforeDeadlines;

  /// No description provided for @settings_saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get settings_saveChanges;

  /// No description provided for @settings_signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settings_signOut;

  /// No description provided for @settings_signOutBody.
  ///
  /// In en, this message translates to:
  /// **'You will need your email and password to come back.'**
  String get settings_signOutBody;

  /// No description provided for @settings_signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of {appName}?'**
  String settings_signOutTitle(String appName);

  /// No description provided for @settings_staySignedIn.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get settings_staySignedIn;

  /// No description provided for @settings_usePhoneLanguage.
  ///
  /// In en, this message translates to:
  /// **'Use the phone language'**
  String get settings_usePhoneLanguage;

  /// No description provided for @tasks_assignTo.
  ///
  /// In en, this message translates to:
  /// **'Assign to'**
  String get tasks_assignTo;

  /// No description provided for @tasks_assigneeRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose who is responsible. A task cannot be saved without an assignee.'**
  String get tasks_assigneeRequired;

  /// No description provided for @tasks_backToTasks.
  ///
  /// In en, this message translates to:
  /// **'Back to tasks'**
  String get tasks_backToTasks;

  /// No description provided for @tasks_boardTitle.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get tasks_boardTitle;

  /// No description provided for @tasks_cannotMoveCard.
  ///
  /// In en, this message translates to:
  /// **'Only the assignee can move this card.'**
  String get tasks_cannotMoveCard;

  /// No description provided for @tasks_changeStatus.
  ///
  /// In en, this message translates to:
  /// **'Change status'**
  String get tasks_changeStatus;

  /// No description provided for @tasks_chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get tasks_chooseDate;

  /// No description provided for @tasks_createAction.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get tasks_createAction;

  /// No description provided for @tasks_createdByOn.
  ///
  /// In en, this message translates to:
  /// **'Created by {name} on {date}.'**
  String tasks_createdByOn(String name, String date);

  /// No description provided for @tasks_dateSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected: {date}'**
  String tasks_dateSelected(String date);

  /// No description provided for @tasks_deadlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get tasks_deadlineLabel;

  /// No description provided for @tasks_deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get tasks_deleteAction;

  /// No description provided for @tasks_deleteBody.
  ///
  /// In en, this message translates to:
  /// **'{title} will be removed for everyone in the team.'**
  String tasks_deleteBody(String title);

  /// No description provided for @tasks_deleteKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep task'**
  String get tasks_deleteKeep;

  /// No description provided for @tasks_deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this task?'**
  String get tasks_deleteTitle;

  /// No description provided for @tasks_doneBody.
  ///
  /// In en, this message translates to:
  /// **'Thank you, {name}. The team is at {done} of {total} tasks.'**
  String tasks_doneBody(String name, int done, int total);

  /// No description provided for @tasks_doneLabel.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tasks_doneLabel;

  /// No description provided for @tasks_doneTitle.
  ///
  /// In en, this message translates to:
  /// **'{title} is done'**
  String tasks_doneTitle(String title);

  /// No description provided for @tasks_dueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get tasks_dueLabel;

  /// No description provided for @tasks_dueTomorrowTag.
  ///
  /// In en, this message translates to:
  /// **'Due tomorrow'**
  String get tasks_dueTomorrowTag;

  /// No description provided for @tasks_editAction.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get tasks_editAction;

  /// No description provided for @tasks_editTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get tasks_editTitle;

  /// No description provided for @tasks_emptyBodyCreator.
  ///
  /// In en, this message translates to:
  /// **'Tasks you own appear here with a date. Add one, or ask a teammate to assign you one.'**
  String get tasks_emptyBodyCreator;

  /// No description provided for @tasks_emptyBodyMember.
  ///
  /// In en, this message translates to:
  /// **'Tasks you own appear here with a date. Ask a Manager or an Admin to assign you one.'**
  String get tasks_emptyBodyMember;

  /// No description provided for @tasks_emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing assigned to you'**
  String get tasks_emptyTitle;

  /// No description provided for @tasks_filterEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get tasks_filterEveryone;

  /// No description provided for @tasks_filterMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get tasks_filterMine;

  /// No description provided for @tasks_labelDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'due tomorrow'**
  String get tasks_labelDueTomorrow;

  /// No description provided for @tasks_labelOverdue.
  ///
  /// In en, this message translates to:
  /// **'overdue'**
  String get tasks_labelOverdue;

  /// No description provided for @tasks_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading tasks'**
  String get tasks_loading;

  /// No description provided for @tasks_memberBanner.
  ///
  /// In en, this message translates to:
  /// **'You can update your own tasks. Only Managers and Admins add or assign tasks.'**
  String get tasks_memberBanner;

  /// No description provided for @tasks_monthsFull.
  ///
  /// In en, this message translates to:
  /// **'January|February|March|April|May|June|July|August|September|October|November|December'**
  String get tasks_monthsFull;

  /// No description provided for @tasks_newTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get tasks_newTask;

  /// No description provided for @tasks_noMembers.
  ///
  /// In en, this message translates to:
  /// **'No teammates found in this team.'**
  String get tasks_noMembers;

  /// No description provided for @tasks_notesHint.
  ///
  /// In en, this message translates to:
  /// **'Add notes or a link (optional)'**
  String get tasks_notesHint;

  /// No description provided for @tasks_notesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get tasks_notesLabel;

  /// No description provided for @tasks_onlyOwnerCanChange.
  ///
  /// In en, this message translates to:
  /// **'Only {name} can change the status of this task.'**
  String tasks_onlyOwnerCanChange(String name);

  /// No description provided for @tasks_overdueTag.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get tasks_overdueTag;

  /// No description provided for @tasks_ownerAssignedBy.
  ///
  /// In en, this message translates to:
  /// **'{owner}, assigned by {creator}'**
  String tasks_ownerAssignedBy(String owner, String creator);

  /// No description provided for @tasks_ownerLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get tasks_ownerLabel;

  /// No description provided for @tasks_ownerWithLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, {label}'**
  String tasks_ownerWithLabel(String name, String label);

  /// No description provided for @tasks_pickADate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get tasks_pickADate;

  /// No description provided for @tasks_presetToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasks_presetToday;

  /// No description provided for @tasks_presetTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tasks_presetTomorrow;

  /// No description provided for @tasks_progressCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String tasks_progressCount(int done, int total);

  /// No description provided for @tasks_remindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get tasks_remindMe;

  /// No description provided for @tasks_reminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get tasks_reminderLabel;

  /// No description provided for @tasks_reminderLine.
  ///
  /// In en, this message translates to:
  /// **'Reminder {when}'**
  String tasks_reminderLine(String when);

  /// No description provided for @tasks_reminderOnTheDay.
  ///
  /// In en, this message translates to:
  /// **'On the day'**
  String get tasks_reminderOnTheDay;

  /// No description provided for @tasks_reminderOneDayBefore.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get tasks_reminderOneDayBefore;

  /// No description provided for @tasks_reminderOneHourBefore.
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get tasks_reminderOneHourBefore;

  /// No description provided for @tasks_saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get tasks_saveChanges;

  /// No description provided for @tasks_setDate.
  ///
  /// In en, this message translates to:
  /// **'Set date'**
  String get tasks_setDate;

  /// No description provided for @tasks_statusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tasks_statusDone;

  /// No description provided for @tasks_statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get tasks_statusInProgress;

  /// No description provided for @tasks_statusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get tasks_statusLabel;

  /// No description provided for @tasks_statusTodo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get tasks_statusTodo;

  /// No description provided for @tasks_teamProgress.
  ///
  /// In en, this message translates to:
  /// **'Team progress'**
  String get tasks_teamProgress;

  /// No description provided for @tasks_title.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks_title;

  /// No description provided for @tasks_titleHint.
  ///
  /// In en, this message translates to:
  /// **'Draft survey questions'**
  String get tasks_titleHint;

  /// No description provided for @tasks_titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get tasks_titleLabel;

  /// No description provided for @tasks_titleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a task title.'**
  String get tasks_titleRequired;

  String get tasks_commentsTitle;
  String get tasks_commentsEmpty;
  String get tasks_commentHint;
  String get tasks_commentSend;
  String get tasks_commentEdit;
  String get tasks_commentDelete;
  String get tasks_commentDeleteConfirm;
  String get tasks_commentAdded;
  String get tasks_commentFailed;
  String get tasks_attachmentsTitle;
  String get tasks_attachmentsEmpty;
  String get tasks_attachmentAdd;
  String get tasks_attachmentUploading;
  String get tasks_attachmentOpen;
  String get tasks_attachmentDelete;
  String get tasks_attachmentDeleteConfirm;
  String get tasks_attachmentUploaded;
  String get tasks_attachmentFailed;
  String get tasks_attachmentTooLarge;
  String get tasks_attachmentNoBytes;

  /// No description provided for @tasks_undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get tasks_undo;

  /// No description provided for @teams_alreadyMember.
  ///
  /// In en, this message translates to:
  /// **'You are already in this team.'**
  String get teams_alreadyMember;

  /// No description provided for @teams_changeRoleAction.
  ///
  /// In en, this message translates to:
  /// **'Save role'**
  String get teams_changeRoleAction;

  /// No description provided for @teams_changeRoleSaved.
  ///
  /// In en, this message translates to:
  /// **'Role updated'**
  String get teams_changeRoleSaved;

  /// No description provided for @teams_changeRoleSelfNote.
  ///
  /// In en, this message translates to:
  /// **'You are changing your own role. You may lose access to some actions.'**
  String get teams_changeRoleSelfNote;

  /// No description provided for @teams_changeRoleTitle.
  ///
  /// In en, this message translates to:
  /// **'Change role'**
  String get teams_changeRoleTitle;

  /// No description provided for @teams_changeRoleTitleNamed.
  ///
  /// In en, this message translates to:
  /// **'Role for {name}'**
  String teams_changeRoleTitleNamed(String name);

  /// No description provided for @teams_chooseNewAdminHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a member to make them an Admin.'**
  String get teams_chooseNewAdminHint;

  /// No description provided for @teams_codeInvalid.
  ///
  /// In en, this message translates to:
  /// **'This code is not valid. Check it and try again.'**
  String get teams_codeInvalid;

  /// No description provided for @teams_createAction.
  ///
  /// In en, this message translates to:
  /// **'Create team'**
  String get teams_createAction;

  /// No description provided for @teams_createModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Create a team'**
  String get teams_createModeLabel;

  /// No description provided for @teams_errorNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a team name (1 to 80 characters).'**
  String get teams_errorNameInvalid;

  /// No description provided for @teams_gateLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your teams'**
  String get teams_gateLoading;

  /// No description provided for @teams_inviteAdminOnly.
  ///
  /// In en, this message translates to:
  /// **'Only Admins can see the invite code.'**
  String get teams_inviteAdminOnly;

  /// No description provided for @teams_inviteBody.
  ///
  /// In en, this message translates to:
  /// **'Share this code. Anyone who has it can join the team.'**
  String get teams_inviteBody;

  /// No description provided for @teams_inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Six-character code'**
  String get teams_inviteCodeLabel;

  /// No description provided for @teams_inviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get teams_inviteCopied;

  /// No description provided for @teams_inviteCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get teams_inviteCopy;

  /// No description provided for @teams_inviteCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get teams_inviteCopyLink;

  /// No description provided for @teams_inviteLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get teams_inviteLinkCopied;

  /// No description provided for @teams_inviteLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Share link'**
  String get teams_inviteLinkLabel;

  /// No description provided for @teams_inviteNote.
  ///
  /// In en, this message translates to:
  /// **'People who join start as Members. An Admin can change their role later.'**
  String get teams_inviteNote;

  /// No description provided for @teams_inviteShareLink.
  ///
  /// In en, this message translates to:
  /// **'Share the link'**
  String get teams_inviteShareLink;

  /// No description provided for @teams_inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite members'**
  String get teams_inviteTitle;

  /// No description provided for @teams_joinAction.
  ///
  /// In en, this message translates to:
  /// **'Join team'**
  String get teams_joinAction;

  /// No description provided for @teams_joinBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-character code you were given.'**
  String get teams_joinBody;

  /// No description provided for @teams_joinCodeHint.
  ///
  /// In en, this message translates to:
  /// **'For example QX47MP'**
  String get teams_joinCodeHint;

  /// No description provided for @teams_joinCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get teams_joinCodeLabel;

  /// No description provided for @teams_joinLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the link here'**
  String get teams_joinLinkHint;

  /// No description provided for @teams_joinLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Invite link'**
  String get teams_joinLinkLabel;

  /// No description provided for @teams_joinModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Join with a code'**
  String get teams_joinModeLabel;

  /// No description provided for @teams_joinOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get teams_joinOr;

  /// No description provided for @teams_joinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Type the six-character code from your team, or paste the invite link.'**
  String get teams_joinSubtitle;

  /// No description provided for @teams_joinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join a team'**
  String get teams_joinTitle;

  /// No description provided for @teams_joinedBody.
  ///
  /// In en, this message translates to:
  /// **'You joined {team} as {role}.'**
  String teams_joinedBody(String team, String role);

  /// No description provided for @teams_joinedContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get teams_joinedContinue;

  /// No description provided for @teams_joinedHeading.
  ///
  /// In en, this message translates to:
  /// **'You joined {team}'**
  String teams_joinedHeading(String team);

  /// No description provided for @teams_joinedMemberNote.
  ///
  /// In en, this message translates to:
  /// **'You are a Member. Tasks assigned to you will appear in your list.'**
  String get teams_joinedMemberNote;

  /// No description provided for @teams_joinedSeeTeam.
  ///
  /// In en, this message translates to:
  /// **'See the team'**
  String get teams_joinedSeeTeam;

  /// No description provided for @teams_joinedTitle.
  ///
  /// In en, this message translates to:
  /// **'You are in'**
  String get teams_joinedTitle;

  /// No description provided for @teams_lastAdminAction.
  ///
  /// In en, this message translates to:
  /// **'Make someone else an Admin'**
  String get teams_lastAdminAction;

  /// No description provided for @teams_lastAdminBody.
  ///
  /// In en, this message translates to:
  /// **'Make another member an Admin first, then try again.'**
  String get teams_lastAdminBody;

  /// No description provided for @teams_lastAdminCaption.
  ///
  /// In en, this message translates to:
  /// **'Only Admin'**
  String get teams_lastAdminCaption;

  /// No description provided for @teams_lastAdminDismiss.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get teams_lastAdminDismiss;

  /// No description provided for @teams_lastAdminTitle.
  ///
  /// In en, this message translates to:
  /// **'A team needs at least one Admin'**
  String get teams_lastAdminTitle;

  /// No description provided for @teams_memberGone.
  ///
  /// In en, this message translates to:
  /// **'That person is no longer in the team. The list was refreshed.'**
  String get teams_memberGone;

  /// No description provided for @teams_membersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No members} one{1 member} other{{count} members}}'**
  String teams_membersCount(int count);

  /// No description provided for @teams_membersHeading.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get teams_membersHeading;

  /// No description provided for @teams_membersTitle.
  ///
  /// In en, this message translates to:
  /// **'Team and roles'**
  String get teams_membersTitle;

  /// No description provided for @teams_notAllowed.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to do this.'**
  String get teams_notAllowed;

  /// No description provided for @teams_purposeLabel.
  ///
  /// In en, this message translates to:
  /// **'What is the team for?'**
  String get teams_purposeLabel;

  /// No description provided for @teams_purposeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get teams_purposeOther;

  /// No description provided for @teams_purposeSmallBusiness.
  ///
  /// In en, this message translates to:
  /// **'Small business'**
  String get teams_purposeSmallBusiness;

  /// No description provided for @teams_purposeStudentProject.
  ///
  /// In en, this message translates to:
  /// **'Student project'**
  String get teams_purposeStudentProject;

  /// No description provided for @teams_purposeVolunteerGroup.
  ///
  /// In en, this message translates to:
  /// **'Volunteer group'**
  String get teams_purposeVolunteerGroup;

  /// No description provided for @teams_removeBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will lose access to {team}.'**
  String teams_removeBody(String name, String team);

  /// No description provided for @teams_removeBodyThisTeam.
  ///
  /// In en, this message translates to:
  /// **'{name} will lose access to this team.'**
  String teams_removeBodyThisTeam(String name);

  /// No description provided for @teams_removeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove member'**
  String get teams_removeConfirm;

  /// No description provided for @teams_removeFromTeam.
  ///
  /// In en, this message translates to:
  /// **'Remove from team'**
  String get teams_removeFromTeam;

  /// No description provided for @teams_removeKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep member'**
  String get teams_removeKeep;

  /// No description provided for @teams_removeKeepInTeam.
  ///
  /// In en, this message translates to:
  /// **'Keep in team'**
  String get teams_removeKeepInTeam;

  /// No description provided for @teams_removeTasksKept.
  ///
  /// In en, this message translates to:
  /// **'Tasks they own or are assigned to are not changed.'**
  String get teams_removeTasksKept;

  /// No description provided for @teams_removeTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this member?'**
  String get teams_removeTitle;

  /// No description provided for @teams_removeTitleNamed.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the team?'**
  String teams_removeTitleNamed(String name);

  /// No description provided for @teams_removed.
  ///
  /// In en, this message translates to:
  /// **'Member removed'**
  String get teams_removed;

  /// No description provided for @teams_roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get teams_roleAdmin;

  /// No description provided for @teams_roleAdminDescription.
  ///
  /// In en, this message translates to:
  /// **'Manages members, roles and team settings.'**
  String get teams_roleAdminDescription;

  /// No description provided for @teams_roleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get teams_roleManager;

  /// No description provided for @teams_roleManagerDescription.
  ///
  /// In en, this message translates to:
  /// **'Creates, assigns, edits and deletes tasks.'**
  String get teams_roleManagerDescription;

  /// No description provided for @teams_roleMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get teams_roleMember;

  /// No description provided for @teams_roleMemberDescription.
  ///
  /// In en, this message translates to:
  /// **'Sees the team and updates their own tasks.'**
  String get teams_roleMemberDescription;

  /// No description provided for @teams_rolesInfoAdminCan.
  ///
  /// In en, this message translates to:
  /// **'Admins can do everything a Manager can, and also invite and remove members, change roles and edit the team.'**
  String get teams_rolesInfoAdminCan;

  /// No description provided for @teams_rolesInfoIntro.
  ///
  /// In en, this message translates to:
  /// **'Every team keeps at least one Admin. Roles are checked on the server, not only hidden in the app.'**
  String get teams_rolesInfoIntro;

  /// No description provided for @teams_rolesInfoManagerCan.
  ///
  /// In en, this message translates to:
  /// **'Managers can create tasks, assign them, edit them and delete them.'**
  String get teams_rolesInfoManagerCan;

  /// No description provided for @teams_rolesInfoMemberCan.
  ///
  /// In en, this message translates to:
  /// **'Members can see the team and change the status of their own tasks.'**
  String get teams_rolesInfoMemberCan;

  /// No description provided for @teams_rolesInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'What each role can do'**
  String get teams_rolesInfoTitle;

  /// No description provided for @teams_settingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get teams_settingsSave;

  /// No description provided for @teams_settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Team updated'**
  String get teams_settingsSaved;

  /// No description provided for @teams_settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Team settings'**
  String get teams_settingsTitle;

  /// No description provided for @teams_setupAdminNote.
  ///
  /// In en, this message translates to:
  /// **'You will be the Admin. Add people and set their roles next.'**
  String get teams_setupAdminNote;

  /// No description provided for @teams_setupBody.
  ///
  /// In en, this message translates to:
  /// **'Create a team for your work, or join one with a code.'**
  String get teams_setupBody;

  /// No description provided for @teams_setupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a team, or join one with a code a teammate sent you.'**
  String get teams_setupSubtitle;

  /// No description provided for @teams_setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your team'**
  String get teams_setupTitle;

  /// No description provided for @teams_switcherAddTeam.
  ///
  /// In en, this message translates to:
  /// **'Create or join a team'**
  String get teams_switcherAddTeam;

  /// No description provided for @teams_switcherCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current team'**
  String get teams_switcherCurrent;

  /// No description provided for @teams_switcherRowDetail.
  ///
  /// In en, this message translates to:
  /// **'{role}, {members}'**
  String teams_switcherRowDetail(String role, String members);

  /// No description provided for @teams_switcherTitle.
  ///
  /// In en, this message translates to:
  /// **'Your teams'**
  String get teams_switcherTitle;

  /// No description provided for @teams_teamNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example, Studio 4 Capstone'**
  String get teams_teamNameHint;

  /// No description provided for @teams_teamNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Team name'**
  String get teams_teamNameLabel;

  /// No description provided for @teams_youBadge.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get teams_youBadge;

  /// No description provided for @settings_currentPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get settings_currentPasswordLabel;

  /// No description provided for @settings_currentPasswordWrong.
  ///
  /// In en, this message translates to:
  /// **'This is not your current password.'**
  String get settings_currentPasswordWrong;

  /// No description provided for @settings_newPasswordSame.
  ///
  /// In en, this message translates to:
  /// **'Choose a password different from the current one.'**
  String get settings_newPasswordSame;

  /// No description provided for @settings_changePasswordDone.
  ///
  /// In en, this message translates to:
  /// **'Your password has been changed.'**
  String get settings_changePasswordDone;

  /// No description provided for @auth_checkEmailHint.
  ///
  /// In en, this message translates to:
  /// **'It can take a minute. Check your spam folder, then open the link on this phone.'**
  String get auth_checkEmailHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
