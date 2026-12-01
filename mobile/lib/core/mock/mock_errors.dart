import 'package:tandem/core/network/api_error.dart';

/// Error codes R's mock layer adds. The backend `ErrorCode` does not have them
/// yet, so the future backend owner must add them (see the README milestone).
const String codeInvalidInviteCode = 'INVALID_INVITE_CODE';
const String codeAlreadyMember = 'ALREADY_MEMBER';
const String codeResetLinkInvalid = 'RESET_LINK_INVALID';

/// Codes that already exist in the backend.
const String codeValidation = 'VALIDATION_ERROR';
const String codeNotFound = 'NOT_FOUND';
const String codeForbidden = 'FORBIDDEN';
const String codeEmailTaken = 'EMAIL_TAKEN';
const String codeInvalidCredentials = 'INVALID_CREDENTIALS';
const String codeLastAdmin = 'LAST_ADMIN';

ApiError mockValidationError([String? field]) => ApiError(
  kind: ApiErrorKind.validation,
  code: codeValidation,
  statusCode: 422,
  detail: <String, dynamic>{if (field != null) 'field': field},
);

ApiError mockNotFound() => const ApiError(
  kind: ApiErrorKind.notFound,
  code: codeNotFound,
  statusCode: 404,
);

ApiError mockForbidden() => const ApiError(
  kind: ApiErrorKind.forbidden,
  code: codeForbidden,
  statusCode: 403,
);

ApiError mockEmailTaken() => const ApiError(
  kind: ApiErrorKind.emailTaken,
  code: codeEmailTaken,
  statusCode: 409,
);

ApiError mockInvalidCredentials() => const ApiError(
  kind: ApiErrorKind.invalidCredentials,
  code: codeInvalidCredentials,
  statusCode: 401,
);

/// Same shape as the backend `delete_account` conflict: `detail.team_ids`.
ApiError mockLastAdmin(String teamId) => ApiError(
  kind: ApiErrorKind.lastAdmin,
  code: codeLastAdmin,
  statusCode: 409,
  detail: <String, dynamic>{
    'team_ids': <String>[teamId],
  },
);

/// An invite code that is badly formed or unknown. Both look the same, so a
/// person cannot probe which codes exist.
ApiError mockInvalidInviteCode() => const ApiError(
  kind: ApiErrorKind.notFound,
  code: codeInvalidInviteCode,
  statusCode: 404,
);

ApiError mockAlreadyMember() => const ApiError(
  kind: ApiErrorKind.validation,
  code: codeAlreadyMember,
  statusCode: 409,
);

ApiError mockResetLinkInvalid() => const ApiError(
  kind: ApiErrorKind.validation,
  code: codeResetLinkInvalid,
  statusCode: 400,
);

ApiError mockTaskNotFound() => const ApiError(
  kind: ApiErrorKind.taskNotFound,
  code: 'TASK_NOT_FOUND',
  statusCode: 404,
);

ApiError mockNotAssignee() => const ApiError(
  kind: ApiErrorKind.notAssignee,
  code: 'NOT_ASSIGNEE',
  statusCode: 403,
);

ApiError mockTaskConflict() => const ApiError(
  kind: ApiErrorKind.taskConflict,
  code: 'TASK_CONFLICT',
  statusCode: 409,
);
