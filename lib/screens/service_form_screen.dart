import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/service_record.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Log / edit maintenance record (Stitch "Log Maintenance" design).
class ServiceFormScreen extends StatefulWidget {
  const ServiceFormScreen({super.key, required this.vehicleId, this.record});
  final int vehicleId;
  final ServiceRecord? record;

  @override
  State<ServiceFormScreen> createState() => _ServiceFormScreenState();
}

class _ServiceFormScreenState extends State<ServiceFormScreen> {
  final _form = GlobalKey<FormState>();
  late int _vehicleId = widget.vehicleId;
  late String _type = widget.record?.type ?? serviceTypes.first;
  late DateTime _date = widget.record?.date ?? DateTime.now();
  late final TextEditingController _mileage;
  late final _cost = TextEditingController(
      text: widget.record == null ? '' : _trimZero(widget.record!.cost));
  late final _notes = TextEditingController(text: widget.record?.notes);

  static String _trimZero(double d) =>
      d == d.roundToDouble() ? d.toInt().toString() : d.toString();

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  @override
  void initState() {
    super.initState();
    final current =
        context.read<AppState>().vehicleById(widget.vehicleId)?.mileage ?? 0;
    _mileage = TextEditingController(
      text: widget.record != null
          ? '${widget.record!.mileage}'
          : (current > 0 ? '$current' : ''),
    );
  }

  @override
  void dispose() {
    _mileage.dispose();
    _cost.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final state = context.read<AppState>();
    final isNew = widget.record == null;
    final record = ServiceRecord(
      id: widget.record?.id,
      vehicleId: _vehicleId,
      type: _type,
      date: _date,
      mileage: int.parse(_mileage.text.trim()),
      cost: double.tryParse(_cost.text.trim()) ?? 0,
      notes: _notes.text.trim(),
    );
    await state.saveService(record);

    if (isNew) {
      // Logging a service completes any open reminders of the same type
      // (repeating reminders roll forward automatically).
      final hadReminder = state
          .activeReminders(_vehicleId)
          .any((r) => r.type == _type);
      if (hadReminder) {
        await state.completeRemindersOfType(_vehicleId, _type);
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr(context, 'saved'))));
      Navigator.pop(context);
    }
  }

  Future<void> _delete() async {
    if (!await confirm(context, '${tr(context, 'delete')}?')) return;
    if (!mounted) return;
    await context.read<AppState>().deleteService(widget.record!.id!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final vehicle = state.vehicleById(_vehicleId);
    const gap = SizedBox(height: 16);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Text(tr(
            context, widget.record == null ? 'log_maintenance' : 'edit_service')),
        actions: [
          if (widget.record != null)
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
            // Vehicle selector card
            if (state.vehicles.isNotEmpty) ...[
              FormSection(
                icon: Icons.directions_car_outlined,
                title: tr(context, 'vehicle'),
                trailing: vehicle == null
                    ? null
                    : Pill(
                        label: trn(context, 'current_km', vehicle.mileage),
                        fg: scheme.onSecondaryContainer,
                        bg: scheme.secondaryContainer,
                        fontSize: 12,
                      ),
                child: DropdownButtonFormField<int>(
                  value: vehicle?.id ?? state.vehicles.first.id,
                  isExpanded: true,
                  decoration: const InputDecoration(),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                  items: [
                    for (final v in state.vehicles)
                      DropdownMenuItem(
                        value: v.id,
                        child: Text(
                          v.subtitle.isNotEmpty ? '${v.name} · ${v.subtitle}' : v.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) {
                    if (id == null) return;
                    setState(() {
                      _vehicleId = id;
                      if (widget.record == null) {
                        final km = state.vehicleById(id)?.mileage ?? 0;
                        if (km > 0) _mileage.text = '$km';
                      }
                    });
                  },
                ),
              ),
              gap,
            ],

            // Service Type chips card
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

            // Date & Cost side-by-side cards
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FormSection(
                    icon: Icons.calendar_today_outlined,
                    title: tr(context, 'date'),
                    trailing: GestureDetector(
                      onTap: () => setState(() => _date = DateTime.now()),
                      child: Pill(
                        label: tr(context, 'today'),
                        fg: _isToday(_date)
                            ? AppColors.upcomingFg
                            : scheme.onSurfaceVariant,
                        bg: _isToday(_date)
                            ? AppColors.upcomingBg
                            : scheme.surfaceContainerHigh,
                        fontSize: 12,
                      ),
                    ),
                    child: DateField(
                      value: _date,
                      onChanged: (d) => setState(() => _date = d),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FormSection(
                    icon: Icons.payments_outlined,
                    title: tr(context, 'cost'),
                    child: TextFormField(
                      controller: _cost,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        fontFeatures: tabularFigures,
                      ),
                      decoration: InputDecoration(
                        hintText: '0.00',
                        suffixText: tr(context, 'sar'),
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => optionalDouble(context, v),
                    ),
                  ),
                ),
              ],
            ),
            gap,

            // Odometer card
            FormSection(
              icon: Icons.speed,
              title: tr(context, 'odometer_km'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _mileage,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      fontFeatures: tabularFigures,
                    ),
                    decoration: InputDecoration(
                      hintText: tr(context, 'odometer_hint'),
                      suffixText: tr(context, 'km'),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) => requiredInt(context, v),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline,
                          size: 18, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr(context, 'odometer_info'),
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            gap,

            // Notes card
            FormSection(
              icon: Icons.notes_outlined,
              title: tr(context, 'notes'),
              child: TextFormField(
                controller: _notes,
                decoration: InputDecoration(
                  hintText: tr(context, 'notes_hint'),
                ),
                maxLines: 3,
              ),
            ),
            const SizedBox(height: 24),

            PrimaryButton(
              label: tr(context, 'save_service'),
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
