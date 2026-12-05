/// Locale-aware formatting helpers, service icons, and reminder display text.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/reminder.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

/// OpenType feature list that aligns digits vertically in tables and counters.
const tabularFigures = [FontFeature.tabularFigures()];

/// Formats [d] as a localized short date (e.g. `Oct 14, 2026`).
String fmtDate(BuildContext context, DateTime d) =>
    DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(d);

/// Formats [n] using the active locale's decimal grouping separators.
String fmtNum(BuildContext context, num n) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).languageCode)
        .format(n);

/// Formats [n] as a two-decimal currency amount suffixed with localized SAR.
String fmtMoney(BuildContext context, num n) =>
    '${NumberFormat('#,##0.00', Localizations.localeOf(context).languageCode).format(n)} ${tr(context, 'sar')}';

/// Translates [key] and substitutes `%n` with the localized string for [n].
String trn(BuildContext context, String key, num n) =>
    tr(context, key).replaceAll('%n', fmtNum(context, n));

/// Returns the Material [IconData] representing maintenance service [type].
IconData serviceIcon(String type) {
  switch (type) {
    case 'oil_change':
      return Icons.oil_barrel_outlined;
    case 'tire_rotation':
      return Icons.tire_repair;
    case 'brake_check':
      return Icons.album_outlined;
    case 'battery':
      return Icons.battery_charging_full;
    case 'air_filter':
      return Icons.air;
    case 'inspection':
      return Icons.fact_check_outlined;
    case 'insurance':
      return Icons.shield_outlined;
    case 'registration':
      return Icons.badge_outlined;
    default:
      return Icons.more_horiz;
  }
}

/// Returns a `(foreground, background)` color pair for a service icon box.
(Color, Color) serviceTint(BuildContext context, String type) {
  final scheme = Theme.of(context).colorScheme;
  switch (type) {
    case 'tire_rotation':
    case 'insurance':
      return (scheme.secondary, scheme.secondaryContainer);
    case 'other':
    case 'brake_check':
      return (scheme.onSurfaceVariant, scheme.surfaceContainerHigh);
    default:
      return (AppColors.brand, const Color(0xFFD6E3FF));
  }
}

/// Visual styling bundle for a [ReminderStatus] badge or count card.
class StatusStyle {
  /// Creates a [StatusStyle] with localized [label], [icon], and colors.
  const StatusStyle(this.label, this.icon, this.fg, this.bg);

  /// Localized status text (e.g. `Overdue`, `Due soon`, `Upcoming`).
  final String label;

  /// Leading status icon.
  final IconData icon;

  /// High-contrast foreground color for text and icon.
  final Color fg;

  /// Tinted container background color.
  final Color bg;
}

/// Maps [s] to its localized label, icon, and semantic color tokens.
StatusStyle statusStyle(BuildContext context, ReminderStatus s) => switch (s) {
      ReminderStatus.overdue => StatusStyle(
          tr(context, 'overdue'),
          Icons.error_outline,
          AppColors.overdueFg,
          AppColors.overdueBg,
        ),
      ReminderStatus.dueSoon => StatusStyle(
          tr(context, 'due_soon'),
          Icons.schedule,
          AppColors.soonFg,
          AppColors.soonBg,
        ),
      ReminderStatus.upcoming => StatusStyle(
          tr(context, 'upcoming'),
          Icons.event_repeat,
          AppColors.upcomingFg,
          AppColors.upcomingBg,
        ),
    };

/// Builds a human-readable due description for reminder [r] given [currentKm].
///
/// Combines relative date text (e.g. `Overdue by 12 days`, `Due in 2 days`)
/// and/or odometer target text (e.g. `65,000 km`).
String reminderDueText(BuildContext context, Reminder r, int currentKm) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  String? datePart;
  if (r.dueDate != null) {
    final d = DateTime(r.dueDate!.year, r.dueDate!.month, r.dueDate!.day);
    final days = d.difference(today).inDays;
    if (days < 0) {
      datePart = trn(context, 'overdue_by_days', -days);
    } else if (days == 0) {
      datePart = tr(context, 'due_today');
    } else if (days == 1) {
      datePart = tr(context, 'due_tomorrow');
    } else if (days < 14) {
      datePart = trn(context, 'due_in_days', days);
    } else if (days < 60) {
      datePart = trn(context, 'due_in_weeks', (days / 7).round());
    } else {
      datePart = trn(context, 'due_in_months', (days / 30).round());
    }
  }
  String? kmPart;
  if (r.dueMileage != null) {
    final left = r.dueMileage! - currentKm;
    if (left < 0) {
      kmPart = trn(context, 'overdue_by_km', -left);
    } else if (datePart == null) {
      kmPart = trn(context, 'due_at_km', r.dueMileage!);
    } else {
      kmPart = '${fmtNum(context, r.dueMileage!)} ${tr(context, 'km')}';
    }
  }
  return [if (datePart != null) datePart, if (kmPart != null) kmPart]
      .join(' • ');
}

/// Returns a formatted repeat interval label for [r], or `null` if non-repeating.
String? repeatText(BuildContext context, Reminder r) {
  final m = (r.repeatMonths ?? 0) > 0 ? r.repeatMonths : null;
  final k = (r.repeatKm ?? 0) > 0 ? r.repeatKm : null;
  if (m == null && k == null) return null;
  if (m != null && k != null) {
    return '${trn(context, 'every_months', m)} / ${fmtNum(context, k)} ${tr(context, 'km')}';
  }
  return m != null
      ? trn(context, 'every_months', m)
      : trn(context, 'every_km', k!);
}
