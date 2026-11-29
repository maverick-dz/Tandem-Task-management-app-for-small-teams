import 'package:tandem/core/domain/validation/field_validators.dart';
import 'package:tandem/l10n/app_localizations.dart';

/// The translated text for a field problem. Every message names what to do,
/// never just that something is wrong.
String nameIssueText(AppLocalizations l10n, FieldIssue issue) =>
    l10n.auth_errorNameTooShort;

String emailIssueText(AppLocalizations l10n, FieldIssue issue) =>
    l10n.auth_errorEmailInvalid;

String passwordIssueText(AppLocalizations l10n, FieldIssue issue) =>
    switch (issue) {
      FieldIssue.required => l10n.auth_errorPasswordRequired,
      FieldIssue.mismatch => l10n.auth_errorPasswordMismatch,
      FieldIssue.tooShort ||
      FieldIssue.tooLong ||
      FieldIssue.invalidFormat => l10n.auth_errorPasswordTooShort,
    };

/// The "repeat the password" field: an empty box and a different password are
/// both fixed the same way.
String confirmIssueText(AppLocalizations l10n, FieldIssue issue) =>
    l10n.auth_errorPasswordMismatch;
