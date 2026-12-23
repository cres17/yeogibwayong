import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/app_label.dart';
import '../../core/utils/time_formatter.dart';
import '../../core/utils/usage_day.dart';
import '../../providers/settings_provider.dart';
import '../../providers/usage_provider.dart';
import '../../services/installed_apps_service.dart';

enum _StatsView { daily, weekly }

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({
    super.key,
    this.active = true,
    this.now = DateTime.now,
  });

  /// 탭이 열려 있는지. 닫혀 있는 동안에는 통계를 조회하지 않는다.
  final bool active;
  final DateTime Function() now;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  _StatsView _view = _StatsView.daily;
  late DateTime _selectedDate = _today();
  // 오늘을 보고 있었다면 날짜가 바뀐 뒤 다시 열 때 새 날짜를 따라간다.
  bool _followsToday = true;
  Map<String, String> _appNames = const {};
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshIfActive);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshIfActive());
  }

  @override
  void didUpdateWidget(StatisticsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshIfActive());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refreshIfActive() {
    if (!mounted || !widget.active) return;
    if (_followsToday) setState(() => _selectedDate = _today());
    _load();
    _loadAppNames();
  }

  Future<void> _loadAppNames() async {
    try {
      final names = await InstalledAppsService.appNames();
      if (mounted) setState(() => _appNames = names);
    } catch (error) {
      debugPrint('App names unavailable: $error');
    }
  }

  void _load() =>
      context.read<UsageProvider>().loadStats(UsageDay.key(_selectedDate));

  /// 하루 시작 시각 전이면 전날이 아직 오늘이다. 감시 서비스가 저장하는 날짜와 맞춘다.
  DateTime _today() {
    final start = UsageDay.start(
      widget.now(),
      context.read<SettingsProvider>().dailyResetHour,
    );
    return DateTime(start.year, start.month, start.day);
  }

  void _shiftDate(int days) {
    final today = _today();
    final next = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day + days,
    );
    setState(() {
      _selectedDate = next.isAfter(today) ? today : next;
      _followsToday = _selectedDate == today;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.select<UsageProvider, bool>((p) => p.statsLoading);
    final error = context.select<UsageProvider, String?>((p) => p.statsError);

    return Scaffold(
      appBar: AppBar(title: const Text('통계')),
      body: Column(
        children: [
          const SizedBox(height: 8),
          SegmentedButton<_StatsView>(
            segments: const [
              ButtonSegment(
                value: _StatsView.daily,
                label: Text('일간'),
                icon: Icon(Icons.today),
              ),
              ButtonSegment(
                value: _StatsView.weekly,
                label: Text('주간'),
                icon: Icon(Icons.date_range),
              ),
            ],
            selected: {_view},
            onSelectionChanged: (s) => setState(() => _view = s.first),
          ),
          const SizedBox(height: 10),
          _DateNavigator(
            date: _selectedDate,
            view: _view,
            onPrev: () => _shiftDate(_view == _StatsView.daily ? -1 : -7),
            onNext: _selectedDate.isBefore(_today())
                ? () => _shiftDate(_view == _StatsView.daily ? 1 : 7)
                : null,
          ),
          Expanded(
            child: error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(error),
                        TextButton(
                          onPressed: _load,
                          child: const Text('다시 시도'),
                        ),
                      ],
                    ),
                  )
                : loading
                ? const Center(child: CircularProgressIndicator())
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: _view == _StatsView.daily
                        ? _DailyStats(appNames: _appNames)
                        : _WeeklyStats(anchorDate: _selectedDate),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DateNavigator extends StatelessWidget {
  const _DateNavigator({
    required this.date,
    required this.view,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime date;
  final _StatsView view;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final label = view == _StatsView.daily
        ? '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}'
        : _weekLabel(date);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
        SizedBox(
          width: 170,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
      ],
    );
  }

  static String _weekLabel(DateTime anchor) {
    final from = DateTime(anchor.year, anchor.month, anchor.day - 6);
    return '${from.month}/${from.day} - ${anchor.month}/${anchor.day}';
  }
}

class _DailyStats extends StatelessWidget {
  const _DailyStats({required this.appNames});

  final Map<String, String> appNames;

  @override
  Widget build(BuildContext context) {
    final rows = context.select<UsageProvider, List<Map<String, dynamic>>>(
      (p) => p.dailyStats,
    );

    if (rows.isEmpty) {
      return const _EmptyPlaceholder(message: '이 날짜에는 사용 기록이 없어요.');
    }

    final names = {
      for (final app in context.read<UsageProvider>().monitoredApps)
        if (app.appName != null) app.packageName: app.appName!,
      ...appNames,
    };
    final usage = [
      for (final row in rows)
        (
          label: appLabel(row['package_name'] as String? ?? '', names),
          seconds: row['duration_seconds'] as int? ?? 0,
        ),
    ];
    final total = usage.fold<int>(0, (sum, app) => sum + app.seconds);
    final longest = usage.fold<int>(
      1,
      (max, app) => app.seconds > max ? app.seconds : max,
    );

    return _ChartCard(
      title: '하루 사용 ${TimeFormatter.formatHHMM(total)}',
      chart: ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: usage.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, index) =>
            _UsageRankRow(usage: usage[index], longestSeconds: longest),
      ),
    );
  }
}

class _UsageRankRow extends StatelessWidget {
  const _UsageRankRow({required this.usage, required this.longestSeconds});

  final ({String label, int seconds}) usage;
  final int longestSeconds;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  usage.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                TimeFormatter.formatHHMM(usage.seconds),
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: usage.seconds / longestSeconds,
                minHeight: 8,
                backgroundColor: cs.surfaceContainerHighest,
                color: cs.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyStats extends StatelessWidget {
  const _WeeklyStats({required this.anchorDate});

  final DateTime anchorDate;

  @override
  Widget build(BuildContext context) {
    final rows = context.select<UsageProvider, List<Map<String, dynamic>>>(
      (p) => p.weeklyStats,
    );

    final values = List.generate(7, (i) {
      final d = DateTime(
        anchorDate.year,
        anchorDate.month,
        anchorDate.day - 6 + i,
      );
      final ds = UsageDay.key(d);
      final match = rows.where((r) => r['date_string'] == ds).firstOrNull;
      return (
        label: _dayLabel(d),
        seconds: match?['total_seconds'] as int? ?? 0,
      );
    });

    final maxSeconds = values.fold<int>(
      0,
      (max, v) => v.seconds > max ? v.seconds : max,
    );
    if (maxSeconds == 0) {
      return const _EmptyPlaceholder(message: '이 기간에는 사용 기록이 없어요.');
    }

    return _ChartCard(
      title: '7일 사용 시간',
      chart: _UsageBarChart(maxY: maxSeconds.toDouble(), values: values),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.chart});

  final String title;
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Expanded(child: chart),
        ],
      ),
    );
  }
}

class _UsageBarChart extends StatelessWidget {
  const _UsageBarChart({required this.maxY, required this.values});

  final double maxY;
  final List<({String label, int seconds})> values;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return BarChart(
      BarChartData(
        maxY: maxY * 1.2,
        barGroups: [
          for (var i = 0; i < values.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i].seconds.toDouble(),
                  color: cs.primary,
                  width: 24,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                ),
              ],
            ),
        ],
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: _niceInterval(maxY),
          getDrawingHorizontalLine: (_) =>
              FlLine(color: cs.outlineVariant, strokeWidth: 0.8),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 52,
              interval: _niceInterval(maxY),
              getTitlesWidget: (value, meta) {
                if (value == 0) return const SizedBox.shrink();
                return Text(
                  TimeFormatter.formatHHMM(value.toInt()),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= values.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    values[idx].label,
                    style: const TextStyle(fontSize: 10),
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => cs.surfaceContainerHighest,
            getTooltipItem: (group, groupIdx, rod, rodIdx) {
              final item = values[group.x];
              return BarTooltipItem(
                '${item.label}\n${TimeFormatter.formatHHMM(item.seconds)}',
                TextStyle(color: cs.onSurface, fontSize: 11),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EmptyPlaceholder extends StatelessWidget {
  const _EmptyPlaceholder({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bar_chart, size: 64, color: cs.outline),
          const SizedBox(height: 12),
          Text(message, style: TextStyle(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

double _niceInterval(double maxVal) {
  if (maxVal <= 300) return 60;
  if (maxVal <= 1800) return 300;
  if (maxVal <= 7200) return 1800;
  return 3600;
}

String _dayLabel(DateTime d) {
  const days = ['월', '화', '수', '목', '금', '토', '일'];
  return days[d.weekday - 1];
}
