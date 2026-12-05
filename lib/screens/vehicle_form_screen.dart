import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/vehicle.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class VehicleFormScreen extends StatefulWidget {
  const VehicleFormScreen({super.key, this.vehicle});
  final Vehicle? vehicle;

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  static const int _maxYear = 2026;
  static const int _minYear = 1980;
  static final List<int> _years =
      List.generate(_maxYear - _minYear + 1, (i) => _maxYear - i);

  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.vehicle?.name);
  late final _make = TextEditingController(text: widget.vehicle?.make);
  late final _model = TextEditingController(text: widget.vehicle?.model);
  late int? _year = _years.contains(widget.vehicle?.year)
      ? widget.vehicle?.year
      : null;
  late final _plate = TextEditingController(text: widget.vehicle?.plate);
  late final _mileage =
      TextEditingController(text: (widget.vehicle?.mileage ?? 0).toString());

  @override
  void dispose() {
    for (final c in [_name, _make, _model, _plate, _mileage]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final v = Vehicle(
      id: widget.vehicle?.id,
      name: _name.text.trim(),
      make: _make.text.trim(),
      model: _model.text.trim(),
      year: _year,
      plate: _plate.text.trim(),
      mileage: int.parse(_mileage.text.trim()),
    );
    await context.read<AppState>().saveVehicle(v);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Text(tr(
            context, widget.vehicle == null ? 'add_vehicle' : 'edit_vehicle')),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            FormSection(
              icon: Icons.directions_car_outlined,
              title: tr(context, 'vehicle_info'),
              child: Column(children: [
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: tr(context, 'name')),
                  validator: (v) => requiredText(context, v),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: TextFormField(
                      controller: _make,
                      decoration:
                          InputDecoration(labelText: tr(context, 'make')),
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _model,
                      decoration:
                          InputDecoration(labelText: tr(context, 'model')),
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _year,
                      isExpanded: true,
                      menuMaxHeight: 300,
                      style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontFeatures: tabularFigures,
                      ),
                      decoration:
                          InputDecoration(labelText: tr(context, 'year')),
                      items: [
                        for (final y in _years)
                          DropdownMenuItem<int>(
                            value: y,
                            child: Text('$y'),
                          ),
                      ],
                      onChanged: (y) => setState(() => _year = y),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _plate,
                      decoration:
                          InputDecoration(labelText: tr(context, 'plate')),
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                ]),
              ]),
            ),
            gap,
            FormSection(
              icon: Icons.speed,
              title: tr(context, 'odometer_km'),
              child: TextFormField(
                controller: _mileage,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  fontFeatures: tabularFigures,
                ),
                decoration: InputDecoration(
                  labelText: tr(context, 'current_mileage'),
                  suffixText: tr(context, 'km'),
                ),
                keyboardType: TextInputType.number,
                validator: (v) => requiredInt(context, v),
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: tr(context, 'save_vehicle'),
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
