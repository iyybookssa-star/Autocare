/// Settings tab managing language/RTL, alert defaults, theme mode, and app info.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/app_widgets.dart';
import '../../state/app_state.dart';

/// Displays offline storage status, language switcher, notification settings, and theme toggle.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final subtle = TextStyle(fontSize: 13, color: scheme.onSurfaceVariant);
    const titleStyle = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);

    return Scaffold(
      appBar: BrandAppBar(section: tr(context, 'settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          SurfaceCard(
            child: Row(children: [
              IconBox(
                icon: Icons.garage_outlined,
                size: 56,
                radius: 28,
                fg: scheme.primary,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(context, 'local_garage'), style: titleStyle),
                      const SizedBox(height: 2),
                      Text(
                        tr(context, 'local_garage_sub'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: subtle,
                      ),
                    ]),
              ),
              const SizedBox(width: 8),
              Pill(
                label: tr(context, 'active'),
                icon: Icons.check_circle_outline,
                fg: scheme.onSecondaryContainer,
                bg: scheme.secondaryContainer,
              ),
            ]),
          ),
          SectionHeader(tr(context, 'language_region'), accent: true),
          SurfaceCard(
            padding: EdgeInsets.zero,
            clip: true,
            child: Column(children: [
              _LanguageTile(
                badge: 'EN',
                title: 'English',
                subtitle: tr(context, 'default_ltr'),
                selected: state.lang == 'en',
                onTap: () => context.read<AppState>().setLang('en'),
              ),
              const Divider(indent: 16, endIndent: 16),
              _LanguageTile(
                badge: 'ع',
                title: 'العربية',
                subtitle: tr(context, 'arabic_label'),
                selected: state.lang == 'ar',
                onTap: () => context.read<AppState>().setLang('ar'),
              ),
              Container(
                color: scheme.surfaceContainerLow,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child:
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.format_textdirection_r_to_l,
                      size: 20, color: scheme.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(tr(context, 'rtl_info'), style: subtle)),
                ]),
              ),
            ]),
          ),
          SectionHeader(tr(context, 'notifications'), accent: true),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(children: [
                  IconBox(
                    icon: Icons.notifications_active_outlined,
                    fg: scheme.secondary,
                    bg: scheme.secondaryContainer,
                    size: 44,
                    radius: 10,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr(context, 'service_alerts'),
                              style: titleStyle),
                          Text(tr(context, 'verify_alerts'), style: subtle),
                        ]),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.primary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                      ),
                      onPressed: () =>
                          context.read<AppState>().testNotification(),
                      child: Text(
                        tr(context, 'test_btn'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ]),
              ),
              const Divider(),
              _DefaultTile(
                icon: Icons.edit_calendar_outlined,
                title: tr(context, 'time_default'),
                subtitle: tr(context, 'time_default_sub'),
                value: trn(context, 'n_days_before', state.defaultDaysBefore),
                onTap: () async {
                  final v = await promptInt(
                    context,
                    title: tr(context, 'time_default'),
                    initial: state.defaultDaysBefore,
                    suffix: tr(context, 'days'),
                  );
                  if (v != null && v >= 0 && context.mounted) {
                    await context.read<AppState>().setDefaultDaysBefore(v);
                  }
                },
              ),
              const Divider(),
              _DefaultTile(
                icon: Icons.speed,
                title: tr(context, 'mileage_default'),
                subtitle: tr(context, 'mileage_default_sub'),
                value: trn(context, 'n_km_before', state.defaultKmBefore),
                onTap: () async {
                  final v = await promptInt(
                    context,
                    title: tr(context, 'mileage_default'),
                    initial: state.defaultKmBefore,
                    suffix: tr(context, 'km'),
                  );
                  if (v != null && v >= 0 && context.mounted) {
                    await context.read<AppState>().setDefaultKmBefore(v);
                  }
                },
              ),
            ]),
          ),
          SectionHeader(tr(context, 'appearance'), accent: true),
          SurfaceCard(
            child: Row(children: [
              IconBox(
                icon: state.darkMode
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                size: 44,
                radius: 10,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(context, 'app_theme'), style: titleStyle),
                      Text(
                        tr(context,
                            state.darkMode ? 'dark_active' : 'light_active'),
                        style: subtle,
                      ),
                    ]),
              ),
              PillToggle<bool>(
                compact: true,
                value: state.darkMode,
                options: [
                  (false, tr(context, 'light'), Icons.light_mode_outlined),
                  (true, tr(context, 'dark'), Icons.dark_mode_outlined),
                ],
                onChanged: (v) => context.read<AppState>().setDarkMode(v),
              ),
            ]),
          ),
          SectionHeader(tr(context, 'about'), accent: true),
          SurfaceCard(
            child: Row(children: [
              IconBox(
                icon: Icons.storage_outlined,
                fg: scheme.onSurfaceVariant,
                bg: scheme.surfaceContainerHigh,
                size: 44,
                radius: 10,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(context, 'about_title'), style: titleStyle),
                      const SizedBox(height: 2),
                      Text(tr(context, 'about_sub'), style: subtle),
                    ]),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

/// Selectable language option row with a leading monogram badge and checkmark.
class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String badge;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary.withOpacity(0.06) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? scheme.primary : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                          fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                  ]),
            ),
            if (selected)
              Icon(Icons.check_circle_outline, color: scheme.primary, size: 28),
          ]),
        ),
      ),
    );
  }
}

/// Tappable setting row displaying a configurable default threshold as a pill.
class _DefaultTile extends StatelessWidget {
  const _DefaultTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(children: [
          Icon(icon, color: scheme.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Pill(
            label: value,
            fg: const Color(0xFF001B3D),
            bg: const Color(0xFFD6E3FF),
            fontSize: 13,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          ),
        ]),
      ),
    );
  }
}
