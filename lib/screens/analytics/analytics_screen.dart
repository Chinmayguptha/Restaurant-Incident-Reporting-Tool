import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive.dart';
import '../../models/incident.dart';
import '../../services/auth_service.dart';
import '../../services/incident_service.dart';
import '../../widgets/stat_card.dart';

final analyticsDataProvider = FutureProvider<List<Incident>>((ref) async {
  final user = ref.watch(currentAppUserProvider).valueOrNull;
  return ref.read(incidentServiceProvider).getAllForAnalytics(user: user);
});

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(analyticsDataProvider);
    final padding = Responsive.pagePadding(context);

    return dataAsync.when(
      data: (incidents) {
        final byCategory = _countBy(incidents, (i) => i.category);
        final bySeverity = _countBy(incidents, (i) => i.severity);
        final byStatus = _countBy(incidents, (i) => i.status);
        final open = incidents.where((i) => i.status == 'Open').length;
        final critical = incidents.where((i) => i.severity == 'Critical').length;
        final resolved = incidents.where((i) => i.status == 'Resolved').length;

        return SingleChildScrollView(
          padding: padding,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: Responsive.contentMaxWidth(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Analytics Dashboard',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Operational insights across incidents.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = Responsive.gridColumns(context);
                      final statCols = cols == 1 ? 1 : 2;
                      return GridView.count(
                        crossAxisCount: statCols,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 2.2,
                        children: [
                          StatCard(
                            title: 'Total',
                            value: '${incidents.length}',
                            icon: Icons.analytics_outlined,
                            color: AppTheme.primary,
                          ),
                          StatCard(
                            title: 'Open',
                            value: '$open',
                            icon: Icons.pending,
                            color: AppTheme.statusColor('Open'),
                          ),
                          StatCard(
                            title: 'Critical',
                            value: '$critical',
                            icon: Icons.warning,
                            color: AppTheme.danger,
                          ),
                          StatCard(
                            title: 'Resolved',
                            value: '$resolved',
                            icon: Icons.check_circle,
                            color: AppTheme.success,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  if (Responsive.isMobile(context))
                    Column(
                      children: [
                        _PieChartCard(title: 'By Category', data: byCategory),
                        const SizedBox(height: 16),
                        _PieChartCard(title: 'By Severity', data: bySeverity),
                        const SizedBox(height: 16),
                        _BarChartCard(title: 'By Status', data: byStatus),
                      ],
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              _PieChartCard(title: 'By Category', data: byCategory),
                              const SizedBox(height: 16),
                              _PieChartCard(title: 'By Severity', data: bySeverity),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _BarChartCard(title: 'By Status', data: byStatus),
                        ),
                      ],
                    ),
                  const SizedBox(height: 24),
                  _TrendCard(incidents: incidents),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Map<String, int> _countBy(
    List<Incident> incidents,
    String Function(Incident) getter,
  ) {
    final map = <String, int>{};
    for (final i in incidents) {
      final key = getter(i);
      map[key] = (map[key] ?? 0) + 1;
    }
    return map;
  }
}

class _PieChartCard extends StatelessWidget {
  const _PieChartCard({required this.title, required this.data});

  final String title;
  final Map<String, int> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('$title — No data'),
        ),
      );
    }

    final colors = [
      AppTheme.primary,
      AppTheme.secondary,
      AppTheme.success,
      AppTheme.warning,
      AppTheme.danger,
      Colors.blue,
      Colors.purple,
    ];

    final sections = data.entries.toList().asMap().entries.map((entry) {
      final i = entry.key;
      final e = entry.value;
      return PieChartSectionData(
        value: e.value.toDouble(),
        title: '${e.value}',
        color: colors[i % colors.length],
        radius: 50,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(sections: sections, centerSpaceRadius: 30),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: data.entries.toList().asMap().entries.map((entry) {
                final i = entry.key;
                final e = entry.value;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: colors[i % colors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('${e.key} (${e.value})', style: const TextStyle(fontSize: 12)),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarChartCard extends StatelessWidget {
  const _BarChartCard({required this.title, required this.data});

  final String title;
  final Map<String, int> data;

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.toList();
    final maxY = entries.isEmpty
        ? 1.0
        : entries.map((e) => e.value).reduce((a, b) => a > b ? a : b).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            SizedBox(
              height: 220,
              child: BarChart(
                BarChartData(
                  maxY: maxY + 1,
                  barGroups: List.generate(entries.length, (i) {
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: entries[i].value.toDouble(),
                          color: AppTheme.statusColor(entries[i].key),
                          width: 24,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ],
                    );
                  }),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= entries.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              entries[i].key.split(' ').first,
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                    ),
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.incidents});

  final List<Incident> incidents;

  @override
  Widget build(BuildContext context) {
    final last7 = List.generate(7, (i) {
      final day = DateTime.now().subtract(Duration(days: 6 - i));
      final count = incidents.where((inc) {
        return inc.createdAt.year == day.year &&
            inc.createdAt.month == day.month &&
            inc.createdAt.day == day.day;
      }).length;
      return count.toDouble();
    });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Incidents — Last 7 Days',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: true),
                  titlesData: const FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                    ),
                    bottomTitles: AxisTitles(),
                    topTitles: AxisTitles(),
                    rightTitles: AxisTitles(),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(
                        7,
                        (i) => FlSpot(i.toDouble(), last7[i]),
                      ),
                      isCurved: true,
                      color: AppTheme.primary,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.primary.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
