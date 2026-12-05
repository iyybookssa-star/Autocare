/// Reusable form field validators with localized error messages.
library;

import 'package:flutter/widgets.dart';

import '../l10n/app_strings.dart';

/// Validates that [v] is non-null and not blank.
///
/// Returns a localized error string when empty, or `null` if valid.
String? requiredText(BuildContext context, String? v) =>
    (v == null || v.trim().isEmpty) ? tr(context, 'required') : null;

/// Validates that [v], when provided, parses as a whole integer.
///
/// Returns `null` when [v] is empty or a valid integer, or a localized error.
String? optionalInt(BuildContext context, String? v) {
  if (v == null || v.trim().isEmpty) return null;
  return int.tryParse(v.trim()) == null ? tr(context, 'invalid_number') : null;
}

/// Validates that [v] is non-empty and parses as a whole integer.
///
/// Returns a localized error string if blank or invalid, or `null` if valid.
String? requiredInt(BuildContext context, String? v) =>
    requiredText(context, v) ?? optionalInt(context, v);

/// Validates that [v], when provided, parses as a decimal number.
///
/// Returns `null` when [v] is empty or a valid `double`, or a localized error.
String? optionalDouble(BuildContext context, String? v) {
  if (v == null || v.trim().isEmpty) return null;
  return double.tryParse(v.trim()) == null
      ? tr(context, 'invalid_number')
      : null;
}
