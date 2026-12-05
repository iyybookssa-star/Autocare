/// Costs analytics tab with monthly/yearly totals, bar chart, and category breakdown.
library;

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/service_record.dart';
import '../../state/app_state.dart';
import '../services/service_form_screen.dart';

/// Displays maintenance spending summaries, an interactive monthly chart, and expense lists.
class CostsScreen extends StatefulWidget {
  const CostsScreen({super.key});

  @override
  State<CostsScreen> createState() => _CostsScreenState();
}

class _CostsScreenState extends State<CostsScreen> {
  int? _vehicleId; // null = all vehicles
  int _year = DateTime.now().year;
  int _month = DateTime.now().month; // 1..12, active bar selection
  bool _yearly = true;
  bool _byCategory = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (_vehicleId != null && state.vehicleById(_vehicleId!) == null) {
      _vehicleId = null;
    }
    final lang = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();

    bool inVehicle(ServiceRecord s) =>
        _vehicleId == null || s.vehicleId == _vehicleId;
    final yearRecords = state.services
        .where((s) => s.date.year == _year && inVehicle(s))
        .toList();
    final prevYearTotal = state.services
        .where((s) => s.date.year == _year - 1 && inVehicle(s))
        .fold<double>(0, (a, s) => a + s.cost);

    final monthly = List<double>.filled(12, 0);
    for (final s in yearRecords) {
      monthly[s.date.month - 1] += s.cost;
    }
    final yearTotal = monthly.fold<double>(0, (a, b) => a + b);
    // Use elapsed months for the current year so the monthly average isn't diluted by future months.
    final monthsElapsed = _year == now.year ? now.month : 12;
    final avg = monthsElapsed == 0 ? 0.0 : yearTotal / monthsElapsed;

    final scoped = _yearly
        ? yearRecords
        : yearRecords.where((s) => s.date.month == _month).toList();
    final scopedTotal = _yearly ? yearTotal : monthly[_month - 1];

    String? compare;
    bool compareDown = true;
    if (_yearly && prevYearTotal > 0) {
      final pct = ((yearTotal - prevYearTotal) / prevYearTotal * 100).round();
      compareDown = pct <= 0;
      compare = trn(
        context,
        compareDown ? 'below_last_year' : 'above_last_year',
        pct.abs(),
      );
    } else if (!_yearly && avg > 0) {
      final pct = ((scopedTotal - avg) / avg * 100).round();
      compareDown = pct <= 0;
      compare = trn(
        context,
        compareDown ? 'below_avg' : 'above_avg',
        pct.abs(),
      );
    }

    String monthName(int m, {bool short = true}) => short
        ? DateFormat.MMM(lang).format(DateTime(2000, m))
        : DateFormat.MMMM(lang).format(DateTime(2000, m));
    String axisLabel(int m) =>
        lang == 'ar' ? '$m' : monthName(m).substring(0, 3);

    final vehicleLabel = _vehicleId == null
        ? tr(context, 'all_vehicles')
        : state.vehicleById(_vehicleId!)!.name;

    final maxMonth = monthly.reduce(math.max);

    return Scaffold(
      appBar: BrandAppBar(
        section: tr(context, 'costs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => setState(() => _year--),
          ),
          Text(
            '$_year',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              fontFeatures: tabularFigures,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: _year >= now.year ? null : () => setState(() => _year++),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          PillToggle<bool>(
            solid: true,
            value: _yearly,
            options: [
              (false, tr(context, 'monthly'), null),
              (true, tr(context, 'yearly'), null),
            ],
            onChanged: (v) => setState(() => _yearly = v),
          ),
          const SizedBox(height: 16),
          SurfaceCard(
            padding: const EdgeInsets.all(18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(
                    tr(context, 'total_spent_in').replaceAll(
                      '%s',
                      _yearly
                          ? '$_year'
                          : '${monthName(_month, short: false)} $_year',
                    ),
                    style:
                        TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
                  ),
                ),
                if (compare != null)
                  Pill(
                    label: compare,
                    icon: compareDown ? Icons.trending_down : Icons.trending_up,
                    fg: compareDown
                        ? AppColors.upcomingFg
                        : AppColors.overdueFg,
                    bg: compareDown
                        ? AppColors.upcomingBg
                        : AppColors.overdueBg,
                  ),
              ]),
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      fmtMoney(context, scopedTotal),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(
                    fmtMoney(context, avg),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                  Text(
                    tr(context, 'avg_month'),
                    style:
                        TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                  ),
                ]),
              ]),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                PopupMenuButton<int?>(
                  tooltip: tr(context, 'vehicle'),
                  initialValue: _vehicleId,
                  onSelected: (v) => setState(() => _vehicleId = v),
                  itemBuilder: (_) => [
                    PopupMenuItem<int?>(
                      value: null,
                      child: Text(tr(context, 'all_vehicles')),
                    ),
                    for (final v in state.vehicles)
                      PopupMenuItem<int?>(value: v.id, child: Text(v.name)),
                  ],
                  child: Pill(
                    label: '$vehicleLabel  ▾',
                    icon: Icons.directions_car_outlined,
                    fg: scheme.onSurface,
                    bg: scheme.surfaceContainerLow,
                    fontSize: 13,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  ),
                ),
                Pill(
                  label: trn(context, 'n_services', scoped.length),
                  icon: Icons.receipt_long_outlined,
                  fg: scheme.onSurface,
                  bg: scheme.surfaceContainerLow,
                  fontSize: 13,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          SurfaceCard(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(context, 'spending_trend'),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr(context, 'tap_bar'),
                          style: TextStyle(
                              fontSize: 13, color: scheme.onSurfaceVariant),
                        ),
                      ]),
                ),
                Pill(
                  label:
                      '${monthName(_month)}: ${fmtMoney(context, monthly[_month - 1])}',
                  fg: scheme.onSecondaryContainer,
                  bg: scheme.secondaryContainer,
                  fontSize: 13,
                ),
              ]),
              const SizedBox(height: 20),
              SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    maxY: maxMonth == 0 ? 1 : maxMonth * 1.1,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 26,
                          getTitlesWidget: (value, meta) {
                            final m = value.toInt() + 1;
                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              child: Text(
                                axisLabel(m),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: m == _month
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: m == _month
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      enabled: true,
                      handleBuiltInTouches: false,
                      touchCallback: (event, response) {
                        final i = response?.spot?.touchedBarGroupIndex;
                        if (event is FlTapUpEvent && i != null) {
                          setState(() => _month = i + 1);
                        }
                      },
                    ),
                    barGroups: [
                      for (var m = 0; m < 12; m++)
                        BarChartGroupData(x: m, barRods: [
                          BarChartRodData(
                            toY: monthly[m],
                            width: 16,
                            color: m + 1 == _month
                                ? scheme.primary
                                : (Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? scheme.primary.withOpacity(0.3)
                                    : const Color(0xFFD6E3FF)),
                            borderRadius: BorderRadius.circular(8),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: monthly[m] == 0,
                              toY: (maxMonth == 0 ? 1 : maxMonth) * 0.04,
                              color: scheme.surfaceContainerHigh,
                            ),
                          ),
                        ]),
                    ],
                  ),
                ),
              ),
            ]),
          ),
          SectionHeader(
            tr(context, _byCategory ? 'by_type' : 'recent_expenses'),
            trailing: tr(context, _byCategory ? 'recent' : 'by_category'),
            onTrailing: () => setState(() => _byCategory = !_byCategory),
          ),
          if (scoped.isEmpty)
            SurfaceCard(
              child: Text(
                tr(context, 'no_costs'),
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            )
          else if (_byCategory)
            ..._categoryList(context, scoped, scopedTotal)
          else
            for (final s in (scoped.toList()
              ..sort((a, b) => b.date.compareTo(a.date))))
              _ExpenseTile(record: s),
        ],
      ),
    );
  }

  /// Aggregates [records] by service type and builds ranked progress-bar cards.
  List<Widget> _categoryList(
    BuildContext context,
    List<ServiceRecord> records,
    double total,
  ) {
    final byType = <String, double>{};
    for (final s in records) {
      byType[s.type] = (byType[s.type] ?? 0) + s.cost;
    }
    final entries = byType.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final scheme = Theme.of(context).colorScheme;
    return [
      for (final e in entries)
        SurfaceCard(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Builder(builder: (context) {
              final (fg, bg) = serviceTint(context, e.key);
              return IconBox(
                icon: serviceIcon(e.key),
                fg: fg,
                bg: bg,
                size: 48,
                radius: 24,
              );
            }),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      serviceTypeLabel(context, e.key),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: total == 0 ? 0 : e.value / total,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                      backgroundColor: scheme.surfaceContainerHigh,
                    ),
                  ]),
            ),
            const SizedBox(width: 14),
            Text(
              fmtMoney(context, e.value),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontFeatures: tabularFigures,
              ),
            ),
          ]),
        ),
    ];
  }
}

/// Compact expense row that opens [ServiceFormScreen] when tapped.
class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.record});

  final ServiceRecord record;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final s = record;
    final (fg, bg) = serviceTint(context, s.type);
    final lang = Localizations.localeOf(context).languageCode;
    final vehicle = state.vehicleById(s.vehicleId);
    final sub = [
      DateFormat.MMMd(lang).format(s.date),
      if (s.mileage > 0) '${fmtNum(context, s.mileage)} ${tr(context, 'km')}',
    ].join(' • ');

    return SurfaceCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ServiceFormScreen(vehicleId: s.vehicleId, record: s),
        ),
      ),
      child: Row(children: [
        IconBox(icon: serviceIcon(s.type), fg: fg, bg: bg, size: 48, radius: 24),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              serviceTypeLabel(context, s.type),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
                fontFeatures: tabularFigures,
              ),
            ),
          ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(
            fmtMoney(context, s.cost),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontFeatures: tabularFigures,
            ),
          ),
          if (vehicle != null)
            Text(
              vehicle.name,
              style: TextStyle(fontSize: 12, color: scheme.primary),
            ),
        ]),
      ]),
    );
  }
}
