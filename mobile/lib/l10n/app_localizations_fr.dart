// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Tandem';

  @override
  String get auth_checkEmailBack => 'Retour à la connexion';

  @override
  String get auth_checkEmailBody =>
      'Si un compte existe pour cet e-mail, un lien de réinitialisation est en route.';

  @override
  String get auth_checkEmailOpenLink => 'Continuer avec le lien simulé';

  @override
  String get auth_checkEmailPrototypeNotice =>
      'Ceci est un prototype. Aucun e-mail n\'est envoyé.';

  @override
  String get auth_checkEmailResend => 'Renvoyer';

  @override
  String get auth_checkEmailResent => 'Nous avons renvoyé le lien.';

  @override
  String get auth_checkEmailTitle => 'Vérifiez vos e-mails';

  @override
  String get auth_confirmPasswordHint => 'Répétez le nouveau mot de passe';

  @override
  String get auth_confirmPasswordLabel => 'Confirmer le mot de passe';

  @override
  String get auth_emailHint => 'vous@exemple.com';

  @override
  String get auth_emailLabel => 'E-mail';

  @override
  String get auth_errorConsentRequired =>
      'Acceptez le traitement de vos données pour continuer.';

  @override
  String get auth_errorEmailInvalid => 'Saisissez une adresse e-mail valide.';

  @override
  String get auth_errorNameTooShort =>
      'Saisissez votre nom complet (2 caractères minimum).';

  @override
  String get auth_errorPasswordMismatch =>
      'Les mots de passe ne correspondent pas.';

  @override
  String get auth_errorPasswordRequired => 'Saisissez votre mot de passe.';

  @override
  String get auth_errorPasswordTooShort => 'Utilisez au moins 8 caractères.';

  @override
  String get auth_fullNameHint => 'Votre nom complet';

  @override
  String get auth_fullNameLabel => 'Nom complet';

  @override
  String get auth_hidePassword => 'Masquer le mot de passe';

  @override
  String get auth_newPasswordAction => 'Enregistrer le mot de passe';

  @override
  String get auth_newPasswordDone =>
      'Votre mot de passe a été modifié. Connectez-vous avec le nouveau.';

  @override
  String get auth_newPasswordLabel => 'Nouveau mot de passe';

  @override
  String get auth_newPasswordSubtitle => 'Utilisez au moins 8 caractères.';

  @override
  String get auth_newPasswordTitle => 'Choisissez un nouveau mot de passe';

  @override
  String get auth_passwordHintSignIn => 'Votre mot de passe';

  @override
  String get auth_passwordHintSignUp => 'Au moins 8 caractères';

  @override
  String get auth_passwordLabel => 'Mot de passe';

  @override
  String get auth_resetAction => 'Envoyer le lien';

  @override
  String get auth_resetBack => 'Retour à la connexion';

  @override
  String get auth_resetBody =>
      'Saisissez votre e-mail et nous vous enverrons un lien pour choisir un nouveau mot de passe.';

  @override
  String get auth_resetLinkInvalidAction => 'Demander un nouveau lien';

  @override
  String get auth_resetLinkInvalidBody =>
      'Ce lien n\'est pas valide ou a expiré. Demandez-en un nouveau.';

  @override
  String get auth_resetLinkInvalidTitle => 'Lien non valide';

  @override
  String get auth_resetTitle => 'Réinitialisez votre mot de passe';

  @override
  String get auth_showPassword => 'Afficher le mot de passe';

  @override
  String get auth_signInAction => 'Se connecter';

  @override
  String get auth_signInForgot => 'Mot de passe oublié ?';

  @override
  String get auth_signInNoAccount => 'Pas encore de compte ? Créez-en un';

  @override
  String get auth_signInSubtitle =>
      'Connectez-vous pour voir ce qui est à faire.';

  @override
  String get auth_signInTitle => 'Bon retour';

  @override
  String get auth_signUpAction => 'Créer un compte';

  @override
  String get auth_signUpHaveAccount =>
      'Vous avez déjà un compte ? Connectez-vous';

  @override
  String get auth_signUpPrivacyLink => 'Confidentialité';

  @override
  String get auth_signUpSubtitle =>
      'Utilisez votre vrai nom pour que vos coéquipiers vous reconnaissent.';

  @override
  String get auth_signUpTitle => 'Créez votre compte';

  @override
  String common_appIconLabel(String appName) {
    return 'Logo $appName';
  }

  @override
  String get common_back => 'Retour';

  @override
  String get common_cancel => 'Annuler';

  @override
  String get common_close => 'Fermer';

  @override
  String get common_continue => 'Continuer';

  @override
  String get common_copy => 'Copier';

  @override
  String get common_couldNotSave =>
      'Enregistrement impossible. Vérifiez votre connexion et réessayez.';

  @override
  String get common_done => 'Terminé';

  @override
  String get common_getStarted => 'Commencer';

  @override
  String get common_loadFailed => 'Impossible de charger les données.';

  @override
  String get common_loading => 'Chargement';

  @override
  String get common_monthsShort =>
      'janv.|févr.|mars|avr.|mai|juin|juil.|août|sept.|oct.|nov.|déc.';

  @override
  String get common_navHome => 'Accueil';

  @override
  String get common_navProgress => 'Progression';

  @override
  String get common_navTasks => 'Tâches';

  @override
  String get common_navTeam => 'Équipe';

  @override
  String get common_offlineBanner =>
      'Pas de connexion. Vous pouvez lire les tâches déjà chargées. La modification nécessite une connexion.';

  @override
  String get common_retry => 'Réessayer';

  @override
  String get common_save => 'Enregistrer';

  @override
  String get common_skip => 'Passer';

  @override
  String get common_tagline => 'Qui fait quoi, pour quand.';

  @override
  String get common_weekdaysShort => 'lun.|mar.|mer.|jeu.|ven.|sam.|dim.';

  @override
  String get dashboard_addTask => 'Ajouter une tâche';

  @override
  String dashboard_doneCount(int done, int total) {
    return '$done sur $total tâches terminées';
  }

  @override
  String get dashboard_dueNext => 'Prochaines échéances';

  @override
  String get dashboard_inviteTeammates => 'Inviter vos coéquipiers';

  @override
  String get dashboard_newTeamBody =>
      'Ajoutez trois tâches et invitez vos coéquipiers. Cela prend environ deux minutes.';

  @override
  String get dashboard_newTeamStepAddTasks => 'Ajouter trois tâches';

  @override
  String get dashboard_newTeamStepCreate => 'Créer l’équipe';

  @override
  String get dashboard_newTeamStepInvite => 'Inviter vos coéquipiers';

  @override
  String get dashboard_newTeamTitle => 'Votre équipe est prête';

  @override
  String get dashboard_nothingDueYet => 'Rien à faire pour l’instant';

  @override
  String dashboard_openCount(int count) {
    return '$count en cours';
  }

  @override
  String dashboard_overdueCount(int count) {
    return '$count en retard';
  }

  @override
  String dashboard_percent(int percent) {
    return '$percent%';
  }

  @override
  String get dashboard_seeAll => 'Tout voir';

  @override
  String dashboard_stillOpen(int count) {
    return '$count encore ouvertes';
  }

  @override
  String get dashboard_switchTeam => 'Changer d’équipe';

  @override
  String get dashboard_whoHasWhat => 'Qui s’occupe de quoi';

  @override
  String get errors_emailTaken => 'Cette adresse e-mail est déjà utilisée.';

  @override
  String get errors_forbidden => 'Vous n’avez pas le droit de faire cela.';

  @override
  String get errors_invalidCredentials =>
      'L’e-mail ou le mot de passe est incorrect. Réessayez ou réinitialisez votre mot de passe.';

  @override
  String get errors_lastAdmin =>
      'Nommez un autre administrateur avant de partir.';

  @override
  String get errors_network =>
      'Pas de connexion. Vérifiez votre réseau et réessayez.';

  @override
  String get errors_notAssignee =>
      'Seule la personne assignée peut modifier cette tâche.';

  @override
  String get errors_planRequired =>
      'Cette fonction fait partie d’un plan payant.';

  @override
  String get errors_taskConflict =>
      'Quelqu’un a modifié cette tâche avant vous. Elle a été actualisée.';

  @override
  String get errors_taskNotFound => 'Cette tâche n’existe plus.';

  @override
  String get errors_unauthenticated => 'Connectez-vous pour continuer.';

  @override
  String get errors_unknown => 'Une erreur s’est produite. Réessayez.';

  @override
  String get errors_validation => 'Vérifiez les informations et réessayez.';

  @override
  String notifications_alertsDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count jours',
      one: 'il y a $count jour',
    );
    return '$_temp0';
  }

  @override
  String get notifications_alertsEmptyBody =>
      'Les nouvelles assignations, rappels et retards apparaîtront ici.';

  @override
  String get notifications_alertsEmptyTitle => 'Vous êtes à jour';

  @override
  String notifications_alertsHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count heures',
      one: 'il y a $count heure',
    );
    return '$_temp0';
  }

  @override
  String get notifications_alertsJustNow => 'À l\'instant';

  @override
  String get notifications_alertsMarkAllRead => 'Tout marquer comme lu';

  @override
  String notifications_alertsMemberJoined(String actor, String team) {
    return '$actor a rejoint $team.';
  }

  @override
  String notifications_alertsMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'il y a $count minutes',
      one: 'il y a $count minute',
    );
    return '$_temp0';
  }

  @override
  String get notifications_alertsNew => 'Nouveau';

  @override
  String get notifications_alertsRead => 'Lu';

  @override
  String get notifications_alertsSectionEarlier => 'Plus tôt';

  @override
  String get notifications_alertsSectionToday => 'Aujourd’hui';

  @override
  String get notifications_alertsSomeone => 'Quelqu’un';

  @override
  String notifications_alertsTaskAssigned(String actor, String team) {
    return '$actor vous a assigné une tâche dans $team.';
  }

  @override
  String notifications_alertsTaskCompleted(String actor, String team) {
    return '$actor a terminé une tâche dans $team.';
  }

  @override
  String notifications_alertsTaskOverdue(String team) {
    return 'Une tâche de $team est en retard.';
  }

  @override
  String get errors_memberHasOpenTasks =>
      'Il reste des tâches ouvertes à réassigner. Faites-le d\'abord, puis réessayez.';

  @override
  String get errors_conflict =>
      'Une règle de l\'équipe empêche ce changement. Actualisez et réessayez.';

  @override
  String get settings_deleteAccountDone => 'Votre compte a été supprimé.';

  @override
  String notifications_alertsTaskReminder(String team) {
    return 'Une tâche de $team arrive bientôt à échéance.';
  }

  @override
  String get notifications_alertsTitle => 'Alertes';

  @override
  String get notifications_alertsUnknownTeam => 'votre équipe';

  @override
  String get notifications_alertsUnread => 'Non lu';

  @override
  String notifications_alertsWeeklySummary(String team) {
    return 'Votre résumé hebdomadaire pour $team est prêt.';
  }

  @override
  String get notifications_allowAction => 'Autoriser les rappels';

  @override
  String notifications_allowBody(String appName) {
    return '$appName vous prévient lorsqu’une tâche vous est assignée et avant une échéance. Vous pouvez modifier cela dans les paramètres.';
  }

  @override
  String get notifications_allowNotNow => 'Pas maintenant';

  @override
  String get notifications_allowTitle => 'Autoriser les rappels ?';

  @override
  String get onboarding_body1 =>
      'Un responsable et une date pour chaque tâche, sous les yeux de toute l’équipe.';

  @override
  String get onboarding_body2 =>
      'Le tableau de bord montre ce qui est fait, ce qui est en retard et qui a quoi.';

  @override
  String get onboarding_body3 =>
      'Un rappel par tâche vous parvient avant l’échéance, pas après.';

  @override
  String onboarding_step(int current, int total) {
    return 'Étape $current sur $total';
  }

  @override
  String get onboarding_title1 => 'Chacun voit qui est responsable de quoi';

  @override
  String get onboarding_title2 => 'La progression en un coup d’œil';

  @override
  String get onboarding_title3 => 'Un rappel avant l’échéance';

  @override
  String get progress_allTasks => 'Toutes les tâches';

  @override
  String get progress_byPerson => 'Par personne';

  @override
  String progress_doneCount(int count) {
    return '$count terminées';
  }

  @override
  String progress_inProgressCount(int count) {
    return '$count en cours';
  }

  @override
  String progress_ofTasksDone(int total) {
    return 'sur $total tâches terminées';
  }

  @override
  String get progress_thisWeek => 'Cette semaine';

  @override
  String get progress_title => 'Progression';

  @override
  String progress_todoCount(int count) {
    return '$count à faire';
  }

  @override
  String get settings_assignedToMe => 'Assignées à moi';

  @override
  String get settings_changePassword => 'Changer le mot de passe';

  @override
  String get settings_defaultReminder => 'Rappel par défaut';

  @override
  String get settings_deleteAccount => 'Supprimer le compte';

  @override
  String get settings_deleteAccountBody =>
      'Votre compte et vos données personnelles seront supprimés. Les comptes de démonstration restent en mémoire dans cet aperçu.';

  @override
  String get settings_deleteAccountConfirm => 'Supprimer le compte';

  @override
  String get settings_deleteAccountKeep => 'Conserver le compte';

  @override
  String get settings_deleteAccountTitle => 'Supprimer votre compte ?';

  @override
  String get settings_editProfileTitle => 'Modifier le profil';

  @override
  String get settings_email => 'E-mail';

  @override
  String get settings_emailInvalid => 'Saisissez une adresse e-mail valide.';

  @override
  String get settings_feedbackAbout => 'De quoi s’agit-il ?';

  @override
  String get settings_feedbackEmpty => 'Écrivez d’abord quelques mots.';

  @override
  String get settings_feedbackHint => 'Décrivez-le en quelques mots';

  @override
  String get settings_feedbackIntro =>
      'Dites-nous ce qui aiderait votre équipe. Nous vous prévenons quand c’est fait.';

  @override
  String get settings_feedbackMessage => 'Votre message';

  @override
  String get settings_feedbackSend => 'Envoyer l’avis';

  @override
  String get settings_feedbackThanks =>
      'Merci. Nous avons bien reçu votre message.';

  @override
  String get settings_feedbackTitle => 'Avis';

  @override
  String get settings_fullName => 'Nom complet';

  @override
  String get settings_kindIdea => 'Une idée';

  @override
  String get settings_kindOther => 'Autre chose';

  @override
  String get settings_kindProblem => 'Un problème';

  @override
  String get settings_languageArabicSub => 'Arabe, de droite à gauche';

  @override
  String get settings_languageEnglishSub => 'Anglais';

  @override
  String get settings_languageFrenchSub => 'Français';

  @override
  String get settings_languageLabel => 'Langue';

  @override
  String get settings_languageNote =>
      'L’arabe affiche tous les écrans de droite à gauche.';

  @override
  String get settings_languageTitle => 'Langue';

  @override
  String get settings_nameRequired => 'Saisissez votre nom.';

  @override
  String get settings_notificationsSection => 'Notifications';

  @override
  String get settings_overdueAlerts => 'Alertes de retard';

  @override
  String get settings_policyDelete =>
      'Vous pouvez demander la suppression de votre compte et de vos données à tout moment.';

  @override
  String get settings_policyPush =>
      'Les notifications push contiennent un texte générique, jamais le titre d’une tâche.';

  @override
  String get settings_policyServer =>
      'Les données sont stockées sur un serveur en Algérie.';

  @override
  String get settings_policyStored =>
      'Données conservées : votre nom, votre e-mail, votre appartenance aux équipes et vos tâches.';

  @override
  String get settings_privacyAgree => 'Accepter et continuer';

  @override
  String get settings_privacyConsent =>
      'J’accepte le traitement de mes données personnelles';

  @override
  String settings_privacyIntro(String appName) {
    return '$appName ne conserve que le nécessaire : votre nom, votre e-mail et les tâches de vos équipes.';
  }

  @override
  String get settings_privacyPolicyTitle => 'Politique de confidentialité';

  @override
  String get settings_privacyReadPolicy =>
      'Lire la politique de confidentialité complète';

  @override
  String get settings_privacyStorage =>
      'Vos données sont stockées sur un serveur en Algérie. Les notifications n’affichent jamais le texte des tâches. Vous pouvez demander à tout moment la suppression de votre compte et de vos données.';

  @override
  String get settings_privacyTitle => 'Confidentialité et vos données';

  @override
  String get settings_profileSaved => 'Profil enregistré.';

  @override
  String get settings_profileSettingsTitle => 'Profil et paramètres';

  @override
  String get settings_remindersBeforeDeadlines => 'Rappels avant l’échéance';

  @override
  String get settings_saveChanges => 'Enregistrer les modifications';

  @override
  String get settings_signOut => 'Se déconnecter';

  @override
  String get settings_signOutBody =>
      'Vous aurez besoin de votre e-mail et de votre mot de passe pour revenir.';

  @override
  String settings_signOutTitle(String appName) {
    return 'Se déconnecter de $appName ?';
  }

  @override
  String get settings_staySignedIn => 'Rester connecté';

  @override
  String get settings_usePhoneLanguage => 'Utiliser la langue du téléphone';

  @override
  String get tasks_assignTo => 'Assigner à';

  @override
  String get tasks_assigneeRequired =>
      'Choisissez la personne responsable. Une tâche ne peut pas être enregistrée sans responsable.';

  @override
  String get tasks_backToTasks => 'Retour aux tâches';

  @override
  String get tasks_boardTitle => 'Tableau';

  @override
  String get tasks_cannotMoveCard =>
      'Seule la personne assignée peut déplacer cette carte.';

  @override
  String get tasks_changeStatus => 'Changer le statut';

  @override
  String get tasks_chooseDate => 'Choisir une date';

  @override
  String get tasks_createAction => 'Créer la tâche';

  @override
  String tasks_createdByOn(String name, String date) {
    return 'Créée par $name le $date.';
  }

  @override
  String tasks_dateSelected(String date) {
    return 'Sélection : $date';
  }

  @override
  String get tasks_deadlineLabel => 'Échéance';

  @override
  String get tasks_deleteAction => 'Supprimer la tâche';

  @override
  String tasks_deleteBody(String title) {
    return '$title sera supprimée pour toute l’équipe.';
  }

  @override
  String get tasks_deleteKeep => 'Garder la tâche';

  @override
  String get tasks_deleteTitle => 'Supprimer cette tâche ?';

  @override
  String tasks_doneBody(String name, int done, int total) {
    return 'Merci, $name. L’équipe en est à $done tâches sur $total.';
  }

  @override
  String get tasks_doneLabel => 'Terminée';

  @override
  String tasks_doneTitle(String title) {
    return '$title est terminée';
  }

  @override
  String get tasks_dueLabel => 'Échéance';

  @override
  String get tasks_dueTomorrowTag => 'Pour demain';

  @override
  String get tasks_editAction => 'Modifier la tâche';

  @override
  String get tasks_editTitle => 'Modifier la tâche';

  @override
  String get tasks_emptyBodyCreator =>
      'Les tâches dont vous êtes responsable apparaissent ici avec une date. Ajoutez-en une, ou demandez à un coéquipier de vous en assigner une.';

  @override
  String get tasks_emptyBodyMember =>
      'Les tâches dont vous êtes responsable apparaissent ici avec une date. Demandez à un responsable ou à un administrateur de vous en assigner une.';

  @override
  String get tasks_emptyTitle => 'Aucune tâche ne vous est assignée';

  @override
  String get tasks_filterEveryone => 'Tout le monde';

  @override
  String get tasks_filterMine => 'Mes tâches';

  @override
  String get tasks_labelDueTomorrow => 'à rendre demain';

  @override
  String get tasks_labelOverdue => 'en retard';

  @override
  String get tasks_loading => 'Chargement des tâches';

  @override
  String get tasks_memberBanner =>
      'Vous pouvez mettre à jour vos propres tâches. Seuls les responsables et administrateurs ajoutent ou assignent des tâches.';

  @override
  String get tasks_monthsFull =>
      'janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre';

  @override
  String get tasks_newTask => 'Nouvelle tâche';

  @override
  String get tasks_noMembers => 'Aucun coéquipier trouvé dans cette équipe.';

  @override
  String get tasks_notesHint => 'Ajouter des notes ou un lien (facultatif)';

  @override
  String get tasks_notesLabel => 'Notes';

  @override
  String tasks_onlyOwnerCanChange(String name) {
    return 'Seul(e) $name peut modifier le statut de cette tâche.';
  }

  @override
  String get tasks_overdueTag => 'En retard';

  @override
  String tasks_ownerAssignedBy(String owner, String creator) {
    return '$owner, assignée par $creator';
  }

  @override
  String get tasks_ownerLabel => 'Responsable';

  @override
  String tasks_ownerWithLabel(String name, String label) {
    return '$name, $label';
  }

  @override
  String get tasks_pickADate => 'Choisir une date';

  @override
  String get tasks_presetToday => 'Aujourd’hui';

  @override
  String get tasks_presetTomorrow => 'Demain';

  @override
  String tasks_progressCount(int done, int total) {
    return '$done sur $total';
  }

  @override
  String get tasks_remindMe => 'Me rappeler';

  @override
  String get tasks_reminderLabel => 'Rappel';

  @override
  String tasks_reminderLine(String when) {
    return 'Rappel $when';
  }

  @override
  String get tasks_reminderOnTheDay => 'Le jour même';

  @override
  String get tasks_reminderOneDayBefore => '1 jour avant';

  @override
  String get tasks_reminderOneHourBefore => '1 heure avant';

  @override
  String get tasks_saveChanges => 'Enregistrer les modifications';

  @override
  String get tasks_setDate => 'Valider la date';

  @override
  String get tasks_statusDone => 'Terminée';

  @override
  String get tasks_statusInProgress => 'En cours';

  @override
  String get tasks_statusLabel => 'Statut';

  @override
  String get tasks_statusTodo => 'À faire';

  @override
  String get tasks_teamProgress => 'Progression de l’équipe';

  @override
  String get tasks_title => 'Tâches';

  @override
  String get tasks_titleHint => 'Rédiger les questions du sondage';

  @override
  String get tasks_titleLabel => 'Titre';

  @override
  String get tasks_titleRequired => 'Saisissez un titre de tâche.';

  @override
  String get tasks_commentsTitle => "Commentaires";

  @override
  String get tasks_commentsEmpty => "Aucun commentaire pour le moment. Lancez la discussion.";

  @override
  String get tasks_commentHint => "Écrire un commentaire…";

  @override
  String get tasks_commentSend => "Envoyer";

  @override
  String get tasks_commentEdit => "Modifier le commentaire";

  @override
  String get tasks_commentDelete => "Supprimer le commentaire";

  @override
  String get tasks_commentDeleteConfirm => "Supprimer ce commentaire ?";

  @override
  String get tasks_commentAdded => "Commentaire ajouté.";

  @override
  String get tasks_commentFailed => "Impossible de mettre à jour les commentaires. Réessayez.";

  @override
  String get tasks_attachmentsTitle => "Fichiers joints";

  @override
  String get tasks_attachmentsEmpty => "Aucun fichier joint pour le moment.";

  @override
  String get tasks_attachmentAdd => "Joindre un fichier";

  @override
  String get tasks_attachmentUploading => "Envoi…";

  @override
  String get tasks_attachmentOpen => "Ouvrir le fichier";

  @override
  String get tasks_attachmentDelete => "Supprimer le fichier";

  @override
  String get tasks_attachmentDeleteConfirm => "Supprimer ce fichier joint ?";

  @override
  String get tasks_attachmentUploaded => "Fichier envoyé.";

  @override
  String get tasks_attachmentFailed => "Impossible de mettre à jour les fichiers joints. Réessayez.";

  @override
  String get tasks_attachmentTooLarge => "Le fichier dépasse la limite de 10 Mo.";

  @override
  String get tasks_attachmentNoBytes => "Impossible de lire le fichier sélectionné.";

  @override
  String get tasks_undo => 'Annuler';

  @override
  String get teams_alreadyMember => 'Vous faites déjà partie de cette équipe.';

  @override
  String get teams_changeRoleAction => 'Enregistrer le rôle';

  @override
  String get teams_changeRoleSaved => 'Rôle mis à jour';

  @override
  String get teams_changeRoleSelfNote =>
      'Vous modifiez votre propre rôle. Vous pourriez perdre l’accès à certaines actions.';

  @override
  String get teams_changeRoleTitle => 'Changer le rôle';

  @override
  String teams_changeRoleTitleNamed(String name) {
    return 'Rôle de $name';
  }

  @override
  String get teams_chooseNewAdminHint =>
      'Touchez un membre pour le nommer administrateur.';

  @override
  String get teams_codeInvalid =>
      'Ce code n\'est pas valide. Vérifiez-le et réessayez.';

  @override
  String get teams_createAction => 'Créer l’équipe';

  @override
  String get teams_createModeLabel => 'Créer une équipe';

  @override
  String get teams_errorNameInvalid =>
      'Saisissez un nom d\'équipe (1 à 80 caractères).';

  @override
  String get teams_gateLoading => 'Chargement de vos équipes';

  @override
  String get teams_inviteAdminOnly =>
      'Seuls les administrateurs peuvent voir le code d\'invitation.';

  @override
  String get teams_inviteBody =>
      'Partagez ce code. Toute personne qui l\'a peut rejoindre l\'équipe.';

  @override
  String get teams_inviteCodeLabel => 'Code à six caractères';

  @override
  String get teams_inviteCopied => 'Code copié';

  @override
  String get teams_inviteCopy => 'Copier le code';

  @override
  String get teams_inviteCopyLink => 'Copier le lien';

  @override
  String get teams_inviteLinkCopied => 'Lien copié';

  @override
  String get teams_inviteLinkLabel => 'Lien de partage';

  @override
  String get teams_inviteNote =>
      'Les personnes qui rejoignent commencent comme Membres. Un administrateur peut changer leur rôle ensuite.';

  @override
  String get teams_inviteShareLink => 'Partager le lien';

  @override
  String get teams_inviteTitle => 'Inviter des membres';

  @override
  String get teams_joinAction => 'Rejoindre l’équipe';

  @override
  String get teams_joinBody =>
      'Saisissez le code à 6 caractères que vous avez reçu.';

  @override
  String get teams_joinCodeHint => 'Par exemple QX47MP';

  @override
  String get teams_joinCodeLabel => 'Code d\'invitation';

  @override
  String get teams_joinLinkHint => 'Collez le lien ici';

  @override
  String get teams_joinLinkLabel => 'Lien d’invitation';

  @override
  String get teams_joinModeLabel => 'Rejoindre avec un code';

  @override
  String get teams_joinOr => 'ou';

  @override
  String get teams_joinSubtitle =>
      'Saisissez le code à six caractères de votre équipe, ou collez le lien d’invitation.';

  @override
  String get teams_joinTitle => 'Rejoindre une équipe';

  @override
  String teams_joinedBody(String team, String role) {
    return 'Vous avez rejoint $team en tant que $role.';
  }

  @override
  String get teams_joinedContinue => 'Continuer';

  @override
  String teams_joinedHeading(String team) {
    return 'Vous avez rejoint $team';
  }

  @override
  String get teams_joinedMemberNote =>
      'Vous êtes Membre. Les tâches qui vous sont confiées apparaîtront dans votre liste.';

  @override
  String get teams_joinedSeeTeam => 'Voir l’équipe';

  @override
  String get teams_joinedTitle => 'Vous y êtes';

  @override
  String get teams_lastAdminAction => 'Nommer un autre administrateur';

  @override
  String get teams_lastAdminBody =>
      'Nommez d\'abord un autre membre administrateur, puis réessayez.';

  @override
  String get teams_lastAdminCaption => 'Seul administrateur';

  @override
  String get teams_lastAdminDismiss => 'Compris';

  @override
  String get teams_lastAdminTitle =>
      'Une équipe a besoin d\'au moins un administrateur';

  @override
  String get teams_memberGone =>
      'Cette personne n’est plus dans l’équipe. La liste a été actualisée.';

  @override
  String teams_membersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count membres',
      one: '$count membre',
      zero: 'Aucun membre',
    );
    return '$_temp0';
  }

  @override
  String get teams_membersHeading => 'Membres';

  @override
  String get teams_membersTitle => 'Équipe et rôles';

  @override
  String get teams_notAllowed => 'Vous n\'avez pas le droit de faire cela.';

  @override
  String get teams_purposeLabel => 'À quoi sert l\'équipe ?';

  @override
  String get teams_purposeOther => 'Autre';

  @override
  String get teams_purposeSmallBusiness => 'Petite entreprise';

  @override
  String get teams_purposeStudentProject => 'Projet étudiant';

  @override
  String get teams_purposeVolunteerGroup => 'Groupe de bénévoles';

  @override
  String teams_removeBody(String name, String team) {
    return '$name perdra l’accès à $team.';
  }

  @override
  String teams_removeBodyThisTeam(String name) {
    return '$name perdra l’accès à cette équipe.';
  }

  @override
  String get teams_removeConfirm => 'Retirer le membre';

  @override
  String get teams_removeFromTeam => 'Retirer de l’équipe';

  @override
  String get teams_removeKeep => 'Garder le membre';

  @override
  String get teams_removeKeepInTeam => 'Garder dans l’équipe';

  @override
  String get teams_removeTasksKept =>
      'Les tâches qu’il possède ou qui lui sont assignées ne changent pas.';

  @override
  String get teams_removeTitle => 'Retirer ce membre ?';

  @override
  String teams_removeTitleNamed(String name) {
    return 'Retirer $name de l’équipe ?';
  }

  @override
  String get teams_removed => 'Membre retiré';

  @override
  String get teams_roleAdmin => 'Administrateur';

  @override
  String get teams_roleAdminDescription =>
      'Gère les membres, les rôles et les réglages de l’équipe.';

  @override
  String get teams_roleManager => 'Gestionnaire';

  @override
  String get teams_roleManagerDescription =>
      'Crée, assigne, modifie et supprime des tâches.';

  @override
  String get teams_roleMember => 'Membre';

  @override
  String get teams_roleMemberDescription =>
      'Voit l’équipe et met à jour ses propres tâches.';

  @override
  String get teams_rolesInfoAdminCan =>
      'Les administrateurs peuvent tout ce que fait un gestionnaire, et aussi inviter et retirer des membres, changer les rôles et modifier l’équipe.';

  @override
  String get teams_rolesInfoIntro =>
      'Chaque équipe garde au moins un administrateur. Les rôles sont vérifiés sur le serveur, pas seulement masqués dans l’application.';

  @override
  String get teams_rolesInfoManagerCan =>
      'Les gestionnaires peuvent créer, assigner, modifier et supprimer des tâches.';

  @override
  String get teams_rolesInfoMemberCan =>
      'Les membres peuvent voir l’équipe et changer le statut de leurs propres tâches.';

  @override
  String get teams_rolesInfoTitle => 'Ce que peut faire chaque rôle';

  @override
  String get teams_settingsSave => 'Enregistrer les modifications';

  @override
  String get teams_settingsSaved => 'Équipe mise à jour';

  @override
  String get teams_settingsTitle => 'Réglages de l’équipe';

  @override
  String get teams_setupAdminNote =>
      'Vous serez l\'administrateur. Ajoutez des personnes, puis définissez leurs rôles.';

  @override
  String get teams_setupBody =>
      'Créez une équipe pour votre travail, ou rejoignez-en une avec un code.';

  @override
  String get teams_setupSubtitle =>
      'Créez une équipe, ou rejoignez-en une avec le code envoyé par un coéquipier.';

  @override
  String get teams_setupTitle => 'Configurez votre équipe';

  @override
  String get teams_switcherAddTeam => 'Créer ou rejoindre une équipe';

  @override
  String get teams_switcherCurrent => 'Équipe actuelle';

  @override
  String teams_switcherRowDetail(String role, String members) {
    return '$role, $members';
  }

  @override
  String get teams_switcherTitle => 'Vos équipes';

  @override
  String get teams_teamNameHint => 'Par exemple, Projet de fin d\'études';

  @override
  String get teams_teamNameLabel => 'Nom de l\'équipe';

  @override
  String get teams_youBadge => 'Vous';

  @override
  String get settings_currentPasswordLabel => 'Mot de passe actuel';

  @override
  String get settings_currentPasswordWrong =>
      'Ce n\'est pas votre mot de passe actuel.';

  @override
  String get settings_newPasswordSame =>
      'Choisissez un mot de passe différent de l\'actuel.';

  @override
  String get settings_changePasswordDone => 'Votre mot de passe a été modifié.';

  @override
  String get auth_checkEmailHint =>
      'Cela peut prendre une minute. Vérifiez vos courriers indésirables, puis ouvrez le lien sur ce téléphone.';
}
