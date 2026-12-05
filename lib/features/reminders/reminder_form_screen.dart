/// Add / edit reminder form supporting date, mileage, or combined schedules.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/reminder.dart';
import '../../state/app_state.dart';

/// Scheduling mode determining which trigger fields are shown and persisted.
enum _Mode { date, mileage, both }

/// Form screen for creating or editing a [Reminder] for [vehicleId].
class ReminderFormScreen extends StatefulWidget {
  const ReminderFormScreen({
    super.key,
    required this.vehicleId,
    this.reminder,
    this.initialType,
  });

  /// ID of the vehicle this reminder belongs to.
  final int vehicleId;

  /// Existing reminder to edit, or `null` when creating a new reminder.
  final Reminder? reminder;

  /// Optional pre-selected service type when creating a new reminder.
  final String? initialType;

  @override
  State<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends State<ReminderFormScreen> {
  final _form = GlobalKey<FormState>();
  late String _type;
  late _Mode _mode;
  late DateTime _dueDate;
  late final TextEditingController _dueKm;
  late final TextEditingController _daysBefore;
  late final TextEditingController _kmBefore;
  late final TextEditingController _repeatMonths;
  late final TextEditingController _repeatKm;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final r = widget.reminder;
    final km = state.vehicleById(widget.vehicleId)?.mileage ?? 0;
    final now = DateTime.now();
    _type = r?.type ?? widget.initialType ?? serviceTypes.first;
    _mode = r == null
        ? _Mode.both
        : (r.byDate && r.byMileage)
            ? _Mode.both
            : r.byDate
                ? _Mode.date
                : _Mode.mileage;
    _dueDate = r?.dueDate ?? DateTime(now.year, now.month + 3, now.day);
    _dueKm = TextEditingController(text: '${r?.dueMileage ?? km + 5000}');
    _daysBefore = TextEditingController(
      text: '${r?.notifyDaysBefore ?? state.defaultDaysBefore}',
    );
    _kmBefore = TextEditingController(
      text: '${r?.notifyKmBefore ?? state.defaultKmBefore}',
    );
    _repeatMonths =
        TextEditingController(text: r?.repeatMonths?.toString() ?? '');
    _repeatKm = TextEditingController(text: r?.repeatKm?.toString() ?? '');
  }

  @override
  void dispose() {
    for (final c in [_dueKm, _daysBefore, _kmBefore, _repeatMonths, _repeatKm]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _useDate => _mode != _Mode.mileage;
  bool get _useKm => _mode != _Mode.date;

  /// Validates inputs, persists the reminder, schedules notifications, and pops.
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = context.read<AppState>();
    final r = Reminder(
      id: widget.reminder?.id,
      vehicleId: widget.vehicleId,
      type: _type,
      dueDate: _useDate ? _dueDate : null,
      dueMileage: _useKm ? int.parse(_dueKm.text.trim()) : null,
      notifyDaysBefore: _useDate
          ? int.tryParse(_daysBefore.text.trim()) ?? state.defaultDaysBefore
          : state.defaultDaysBefore,
      notifyKmBefore: _useKm
          ? int.tryParse(_kmBefore.text.trim()) ?? state.defaultKmBefore
          : state.defaultKmBefore,
      repeatMonths: _useDate ? int.tryParse(_repeatMonths.text.trim()) : null,
      repeatKm: _useKm ? int.tryParse(_repeatKm.text.trim()) : null,
    );
    await state.saveReminder(r);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr(context, 'saved'))));
      Navigator.pop(context);
    }
  }

  /// Confirms and deletes the current reminder, then pops the route.
  Future<void> _delete() async {
    if (!await confirm(context, '${tr(context, 'delete')}?')) return;
    if (!mounted) return;
    await context.read<AppState>().deleteReminder(widget.reminder!.id!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    final scheme = Theme.of(context).colorScheme;
    final vehicle = context.watch<AppState>().vehicleById(widget.vehicleId);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Text(tr(
          context,
          widget.reminder == null ? 'add_reminder' : 'edit_reminder',
        )),
        actions: [
          if (widget.reminder != null)
            IconButton(
              tooltip: tr(context, 'delete'),
              icon: const Icon(Icons.delete_outline, color: AppColors.overdueFg),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (vehicle != null) ...[
              SurfaceCard(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  const IconBox(
                    icon: Icons.directions_car_outlined,
                    size: 42,
                    radius: 10,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vehicle.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (vehicle.subtitle.isNotEmpty)
                          Text(
                            vehicle.subtitle,
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Pill(
                    label:
                        '${fmtNum(context, vehicle.mileage)} ${tr(context, 'km')}',
                    fg: scheme.onSecondaryContainer,
                    bg: scheme.secondaryContainer,
                    fontSize: 12,
                  ),
                ]),
              ),
              gap,
            ],
            FormSection(
              icon: Icons.build_outlined,
              title: tr(context, 'service_type'),
              trailing: Text(
                serviceTypeLabel(context, _type),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: scheme.primary,
                ),
              ),
              child: ServiceTypePicker(
                value: _type,
                onChanged: (t) => setState(() => _type = t),
              ),
            ),
            gap,
            FormSection(
              icon: Icons.notifications_active_outlined,
              title: tr(context, 'remind_by'),
              child: PillToggle<_Mode>(
                solid: true,
                value: _mode,
                options: [
                  (_Mode.date, tr(context, 'by_date'), Icons.event),
                  (_Mode.mileage, tr(context, 'by_mileage'), Icons.speed),
                  (_Mode.both, tr(context, 'by_both'), Icons.done_all),
                ],
                onChanged: (m) => setState(() => _mode = m),
              ),
            ),
            gap,
            FormSection(
              icon: Icons.schedule,
              title: tr(context, 'schedule'),
              child: Column(children: [
                if (_useDate)
                  DateField(
                    label: tr(context, 'due_date'),
                    value: _dueDate,
                    firstDate: DateTime(2000),
                    onChanged: (d) => setState(() => _dueDate = d),
                  ),
                if (_useDate && _useKm) const SizedBox(height: 12),
                if (_useKm)
                  TextFormField(
                    controller: _dueKm,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      fontFeatures: tabularFigures,
                    ),
                    decoration: InputDecoration(
                      labelText: tr(context, 'due_mileage'),
                      suffixText: tr(context, 'km'),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) => requiredInt(context, v),
                  ),
              ]),
            ),
            gap,
            FormSection(
              icon: Icons.alarm,
              title: tr(context, 'alert_before'),
              child: Row(children: [
                if (_useDate)
                  Expanded(
                    child: TextFormField(
                      controller: _daysBefore,
                      style: const TextStyle(fontFeatures: tabularFigures),
                      decoration: InputDecoration(
                        labelText: tr(context, 'notify_days_before'),
                        suffixText: tr(context, 'days'),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => optionalInt(context, v),
                    ),
                  ),
                if (_useDate && _useKm) const SizedBox(width: 12),
                if (_useKm)
                  Expanded(
                    child: TextFormField(
                      controller: _kmBefore,
                      style: const TextStyle(fontFeatures: tabularFigures),
                      decoration: InputDecoration(
                        labelText: tr(context, 'notify_km_before'),
                        suffixText: tr(context, 'km'),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => optionalInt(context, v),
                    ),
                  ),
              ]),
            ),
            gap,
            FormSection(
              icon: Icons.repeat,
              title: tr(context, 'repeat'),
              child: Row(children: [
                if (_useDate)
                  Expanded(
                    child: TextFormField(
                      controller: _repeatMonths,
                      style: const TextStyle(fontFeatures: tabularFigures),
                      decoration: InputDecoration(
                        labelText: tr(context, 'repeat_months'),
                        suffixText: tr(context, 'months'),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => optionalInt(context, v),
                    ),
                  ),
                if (_useDate && _useKm) const SizedBox(width: 12),
                if (_useKm)
                  Expanded(
                    child: TextFormField(
                      controller: _repeatKm,
                      style: const TextStyle(fontFeatures: tabularFigures),
                      decoration: InputDecoration(
                        labelText: tr(context, 'repeat_km'),
                        suffixText: tr(context, 'km'),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => optionalInt(context, v),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: tr(context, 'save_reminder'),
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
