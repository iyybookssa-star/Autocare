/// Shared reusable Material 3 UI primitives used across all feature screens.
library;

import 'package:flutter/material.dart';

import '../../models/reminder.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Branded top app bar used on the four primary navigation tabs.
///
/// Displays the AutoCare logo, app title, the current [section] subtitle,
/// and optional trailing [actions].
class BrandAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandAppBar({super.key, required this.section, this.actions});

  /// Localized label of the active tab section.
  final String section;

  /// Optional action widgets placed at the trailing edge of the bar.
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
        Icon(Icons.directions_car_filled_outlined,
            color: scheme.primary, size: 24),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            tr(context, 'app_name'),
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '• $section',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ]),
      actions: actions,
    );
  }
}

/// Elevated white/surface card with 16 px rounded corners and a hairline border.
///
/// Optionally wraps [child] in an [InkWell] when [onTap] is provided.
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

  /// Content displayed inside the card.
  final Widget child;

  /// Internal padding around [child].
  final EdgeInsetsGeometry padding;

  /// Outer margin around the card.
  final EdgeInsetsGeometry margin;

  /// Optional tap callback; enables ripple feedback when non-null.
  final VoidCallback? onTap;

  /// Optional background color override.
  final Color? color;

  /// Forces anti-aliased clipping even when [onTap] is null.
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    return Padding(
      padding: margin,
      child: Material(
        color: color ??
            (dark ? scheme.surfaceContainer : scheme.surfaceContainerLowest),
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
                    : const Color(0x140F172A),
              ),
            ),
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Compact pill-shaped badge with an optional leading [icon].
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

  /// Text displayed inside the pill.
  final String label;

  /// Optional leading icon rendered before [label].
  final IconData? icon;

  /// Foreground color for text and icon.
  final Color? fg;

  /// Container fill color.
  final Color? bg;

  /// Font size for [label] (icon scales relative to this).
  final double fontSize;

  /// Internal padding inside the pill.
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
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: f,
              fontSize: fontSize,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
              fontFeatures: tabularFigures,
            ),
          ),
        ),
      ]),
    );
  }
}

/// Semantic pill displaying a [ReminderStatus] with its matching icon and colors.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  /// Reminder urgency state to render.
  final ReminderStatus status;

  @override
  Widget build(BuildContext context) {
    final s = statusStyle(context, status);
    return Pill(label: s.label, icon: s.icon, fg: s.fg, bg: s.bg);
  }
}

/// Tinted rounded container displaying a centered Material [icon].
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

  /// Icon to display.
  final IconData icon;

  /// Icon foreground color (defaults to [AppColors.brand]).
  final Color? fg;

  /// Container fill color (defaults to light blue tint).
  final Color? bg;

  /// Width and height of the square container.
  final double size;

  /// Corner radius (use `size / 2` for a circle).
  final double radius;

  /// Size of [icon] inside the container.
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

/// Section title row with an optional interactive [trailing] action label.
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.trailing,
    this.onTrailing,
    this.accent = false,
  });

  /// Heading text on the leading side.
  final String title;

  /// Optional secondary label or link on the trailing side.
  final String? trailing;

  /// Optional tap callback for [trailing].
  final VoidCallback? onTrailing;

  /// When `true`, styles [title] in the primary accent color (used in Settings).
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Row(children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: accent ? 15 : 17,
              fontWeight: accent ? FontWeight.w500 : FontWeight.w600,
              color: accent ? scheme.primary : scheme.onSurface,
            ),
          ),
        ),
        if (trailing != null)
          InkWell(
            onTap: onTrailing,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                trailing!,
                style: TextStyle(
                  color: scheme.primary,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Card container grouping a form input under an icon and section [title].
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  /// Leading icon next to [title].
  final IconData icon;

  /// Label describing the field group.
  final String title;

  /// Form control(s) displayed inside the card.
  final Widget child;

  /// Optional widget placed opposite [title] (e.g. a shortcut pill or current value).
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
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ]),
        const SizedBox(height: 12),
        child,
      ]),
    );
  }
}

/// Full-width 56 px primary call-to-action button placed at the bottom of forms.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.check_circle_outline,
  });

  /// Button caption.
  final String label;

  /// Leading icon.
  final IconData icon;

  /// Tap callback; pass `null` to disable the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Centered placeholder shown when a list has no items to display.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});

  /// Illustrative icon shown inside a circular container.
  final IconData icon;

  /// Instructional message displayed below [icon].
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
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tappable form field that opens Flutter's native date picker dialog.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
  });

  /// Optional floating input label.
  final String? label;

  /// Currently selected date.
  final DateTime value;

  /// Called with the newly picked [DateTime] when the user confirms.
  final ValueChanged<DateTime> onChanged;

  /// Earliest selectable date (defaults to Jan 1, 1990).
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
        child: Text(
          fmtDate(context, value),
          style: const TextStyle(fontSize: 16, fontFeatures: tabularFigures),
        ),
      ),
    );
  }
}

/// Multi-row wrap of selectable chips for choosing a maintenance service type.
class ServiceTypePicker extends StatelessWidget {
  const ServiceTypePicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  /// Currently selected service type key from [serviceTypes].
  final String value;

  /// Called with the tapped service type key.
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(serviceIcon(t), size: 18, color: fg),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        serviceTypeLabel(context, t),
                        overflow: TextOverflow.ellipsis,
                        style:
                            TextStyle(color: fg, fontWeight: FontWeight.w500),
                      ),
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

/// Animated pill-style segmented control supporting two or more options.
///
/// Used for Monthly/Yearly, History/Reminders, Date/Mileage/Both, and Light/Dark
/// toggles across the app.
class PillToggle<T> extends StatelessWidget {
  const PillToggle({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.solid = false,
    this.compact = false,
  });

  /// Ordered list of `(value, label, optionalIcon)` tuples to display.
  final List<(T, String, IconData?)> options;

  /// Currently selected value.
  final T value;

  /// Called when the user taps an option.
  final ValueChanged<T> onChanged;

  /// When `true`, highlights the selected segment with the solid primary color.
  final bool solid;

  /// When `true`, shrinks padding and wraps tightly instead of filling width.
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
                    horizontal: compact ? 12 : 16,
                    vertical: compact ? 6 : 12,
                  ),
                  decoration: BoxDecoration(
                    color: v == value
                        ? (solid
                            ? scheme.primary
                            : (dark
                                ? scheme.surfaceContainerLowest
                                : Colors.white))
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(radius),
                    boxShadow: v == value && !solid
                        ? const [
                            BoxShadow(
                              color: Color(0x140F172A),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            )
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(
                          icon,
                          size: compact ? 18 : 20,
                          color: v == value
                              ? (solid ? scheme.onPrimary : scheme.primary)
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 14 : 16,
                            fontWeight: FontWeight.w500,
                            color: v == value
                                ? (solid ? scheme.onPrimary : scheme.primary)
                                : scheme.onSurfaceVariant,
                          ),
                        ),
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

  /// Wraps [child] in [Expanded] for full-width toggles, or returns it as-is.
  static Widget _wrap(bool compact, Widget child) =>
      compact ? child : Expanded(child: child);
}
