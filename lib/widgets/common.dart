import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/strings.dart';
import '../models/reminder.dart';
import '../theme.dart';

// ---------------------------------------------------------------------------
// Formatting
// ---------------------------------------------------------------------------

String fmtDate(BuildContext context, DateTime d) =>
    DateFormat.yMMMd(Localizations.localeOf(context).languageCode).format(d);

String fmtNum(BuildContext context, num n) =>
    NumberFormat.decimalPattern(Localizations.localeOf(context).languageCode)
        .format(n);

String fmtMoney(BuildContext context, num n) =>
    '${NumberFormat('#,##0.00', Localizations.localeOf(context).languageCode).format(n)} ${tr(context, 'sar')}';

/// Translates [key] and replaces `%n` with a localized [n].
String trn(BuildContext context, String key, num n) =>
    tr(context, key).replaceAll('%n', fmtNum(context, n));

const tabularFigures = [FontFeature.tabularFigures()];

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

/// Tinted icon colours per service type (foreground, background).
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

// ---------------------------------------------------------------------------
// Status
// ---------------------------------------------------------------------------

class StatusStyle {
  const StatusStyle(this.label, this.icon, this.fg, this.bg);
  final String label;
  final IconData icon;
  final Color fg;
  final Color bg;
}

StatusStyle statusStyle(BuildContext context, ReminderStatus s) => switch (s) {
      ReminderStatus.overdue => StatusStyle(tr(context, 'overdue'),
          Icons.error_outline, AppColors.overdueFg, AppColors.overdueBg),
      ReminderStatus.dueSoon => StatusStyle(tr(context, 'due_soon'),
          Icons.schedule, AppColors.soonFg, AppColors.soonBg),
      ReminderStatus.upcoming => StatusStyle(tr(context, 'upcoming'),
          Icons.event_repeat, AppColors.upcomingFg, AppColors.upcomingBg),
    };

/// Human readable "due" text, e.g. "Overdue by 12 days", "Due in 2 days • 65,000 km".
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
  return [if (datePart != null) datePart, if (kmPart != null) kmPart].join(' • ');
}

String? repeatText(BuildContext context, Reminder r) {
  final m = (r.repeatMonths ?? 0) > 0 ? r.repeatMonths : null;
  final k = (r.repeatKm ?? 0) > 0 ? r.repeatKm : null;
  if (m == null && k == null) return null;
  if (m != null && k != null) {
    return '${trn(context, 'every_months', m)} / ${fmtNum(context, k)} ${tr(context, 'km')}';
  }
  return m != null ? trn(context, 'every_months', m) : trn(context, 'every_km', k!);
}

// ---------------------------------------------------------------------------
// Building blocks
// ---------------------------------------------------------------------------

/// Branded top app bar used on the four main tabs: "🚗 AutoCare • Section".
class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandAppBar({super.key, required this.section, this.actions});
  final String section;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppBar(
      toolbarHeight: 64,
      titleSpacing: 16,
      title: Row(children: [
        Icon(Icons.directions_car_filled_outlined, color: scheme.primary, size: 24),
        const SizedBox(width: 8),
        Flexible(
          child: Text(tr(context, 'app_name'),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text('• $section',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurfaceVariant)),
        ),
      ]),
      actions: actions,
    );
  }
}

/// White, 16-radius card with a hairline outline (design "Primary Cards").
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.margin = EdgeInsets.zero,
    this.clip = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color? color;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    return Padding(
      padding: margin,
      child: Material(
        color: color ?? (dark ? scheme.surfaceContainer : scheme.surfaceContainerLowest),
        borderRadius: radius,
        clipBehavior: clip || onTap != null ? Clip.antiAlias : Clip.none,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                  color: dark
                      ? scheme.outlineVariant.withOpacity(0.25)
                      : const Color(0x140F172A)),
            ),
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Small rounded pill / chip with optional leading icon.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.icon,
    this.fg,
    this.bg,
    this.fontSize = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  });
  final String label;
  final IconData? icon;
  final Color? fg;
  final Color? bg;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final f = fg ?? scheme.onSurfaceVariant;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg ?? scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: fontSize + 3, color: f),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: f,
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
                fontFeatures: tabularFigures,
              )),
        ),
      ]),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final ReminderStatus status;

  @override
  Widget build(BuildContext context) {
    final s = statusStyle(context, status);
    return Pill(label: s.label, icon: s.icon, fg: s.fg, bg: s.bg);
  }
}

/// Rounded square tile holding an icon.
class IconBox extends StatelessWidget {
  const IconBox({
    super.key,
    required this.icon,
    this.fg,
    this.bg,
    this.size = 48,
    this.radius = 12,
    this.iconSize = 24,
  });
  final IconData icon;
  final Color? fg;
  final Color? bg;
  final double size;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg ?? const Color(0xFFD6E3FF),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, color: fg ?? AppColors.brand, size: iconSize),
    );
  }
}

/// Section heading such as "Active Vehicles" with optional trailing link.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.onTrailing, this.accent = false});
  final String title;
  final String? trailing;
  final VoidCallback? onTrailing;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Row(children: [
        Expanded(
          child: Text(title,
              style: TextStyle(
                fontSize: accent ? 15 : 17,
                fontWeight: accent ? FontWeight.w500 : FontWeight.w600,
                color: accent ? scheme.primary : scheme.onSurface,
              )),
        ),
        if (trailing != null)
          InkWell(
            onTap: onTrailing,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Text(trailing!,
                  style: TextStyle(
                      color: scheme.primary, fontWeight: FontWeight.w500, fontSize: 14)),
            ),
          ),
      ]),
    );
  }
}

/// Card used to group a single form field with an icon label.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });
  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurfaceVariant)),
          ),
          if (trailing != null) trailing!,
        ]),
        const SizedBox(height: 12),
        child,
      ]),
    );
  }
}

/// Full-width primary action button at the bottom of forms.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon = Icons.check_circle_outline});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: scheme.outline),
            ),
            const SizedBox(height: 16),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 15)),
          ],
        ),
      ),
    );
  }
}

/// Date picker form field.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
  });
  final String? label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? firstDate;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: firstDate ?? DateTime(1990),
          lastDate: DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
        ),
        child: Text(fmtDate(context, value),
            style: const TextStyle(fontSize: 16, fontFeatures: tabularFigures)),
      ),
    );
  }
}

/// Wrap of selectable service-type chips (Log Maintenance design).
class ServiceTypePicker extends StatelessWidget {
  const ServiceTypePicker({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final t in serviceTypes)
          Builder(builder: (context) {
            final selected = t == value;
            final fg = selected ? Colors.white : scheme.onSurface;
            return Material(
              color: selected ? AppColors.brand : scheme.surfaceContainerHigh,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onChanged(t),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(serviceIcon(t), size: 18, color: fg),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(serviceTypeLabel(context, t),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: fg, fontWeight: FontWeight.w500)),
                    ),
                  ]),
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// Two-option pill toggle (Monthly / Yearly, History / Reminders, Light / Dark).
class PillToggle<T> extends StatelessWidget {
  const PillToggle({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.solid = false,
    this.compact = false,
  });
  final List<(T, String, IconData?)> options;
  final T value;
  final ValueChanged<T> onChanged;

  /// Solid primary fill for the selected option (Costs), otherwise white.
  final bool solid;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = solid || compact ? 999.0 : 12.0;
    return Container(
      padding: EdgeInsets.all(compact ? 4 : 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(radius + 4),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          for (final (v, label, icon) in options)
            _wrap(
              compact,
              GestureDetector(
                onTap: () => onChanged(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: EdgeInsets.symmetric(
                      horizontal: compact ? 12 : 16, vertical: compact ? 6 : 12),
                  decoration: BoxDecoration(
                    color: v == value
                        ? (solid
                            ? scheme.primary
                            : (dark ? scheme.surfaceContainerLowest : Colors.white))
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(radius),
                    boxShadow: v == value && !solid
                        ? const [BoxShadow(color: Color(0x140F172A), blurRadius: 6, offset: Offset(0, 2))]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon,
                            size: compact ? 18 : 20,
                            color: v == value
                                ? (solid ? scheme.onPrimary : scheme.primary)
                                : scheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 14 : 16,
                              fontWeight: FontWeight.w500,
                              color: v == value
                                  ? (solid ? scheme.onPrimary : scheme.primary)
                                  : scheme.onSurfaceVariant,
                            )),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static Widget _wrap(bool compact, Widget child) =>
      compact ? child : Expanded(child: child);
}

// ---------------------------------------------------------------------------
// Validation & dialogs
// ---------------------------------------------------------------------------

String? requiredText(BuildContext context, String? v) =>
    (v == null || v.trim().isEmpty) ? tr(context, 'required') : null;

String? optionalInt(BuildContext context, String? v) {
  if (v == null || v.trim().isEmpty) return null;
  return int.tryParse(v.trim()) == null ? tr(context, 'invalid_number') : null;
}

String? requiredInt(BuildContext context, String? v) =>
    requiredText(context, v) ?? optionalInt(context, v);

String? optionalDouble(BuildContext context, String? v) {
  if (v == null || v.trim().isEmpty) return null;
  return double.tryParse(v.trim()) == null ? tr(context, 'invalid_number') : null;
}

Future<bool> confirm(BuildContext context, String message) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr(context, 'cancel'))),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr(context, 'yes'))),
      ],
    ),
  );
  return res ?? false;
}

/// Prompts for a whole number. Returns null when cancelled or invalid.
Future<int?> promptInt(BuildContext context,
    {required String title, required int initial, String? suffix}) {
  return showDialog<int>(
    context: context,
    builder: (_) =>
        _IntPromptDialog(title: title, initial: initial, suffix: suffix),
  );
}

class _IntPromptDialog extends StatefulWidget {
  const _IntPromptDialog({
    required this.title,
    required this.initial,
    this.suffix,
  });
  final String title;
  final int initial;
  final String? suffix;

  @override
  State<_IntPromptDialog> createState() => _IntPromptDialogState();
}

class _IntPromptDialogState extends State<_IntPromptDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: '${widget.initial}');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(suffixText: widget.suffix),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, int.tryParse(_ctrl.text.trim())),
          child: Text(tr(context, 'save')),
        ),
      ],
    );
  }
}
