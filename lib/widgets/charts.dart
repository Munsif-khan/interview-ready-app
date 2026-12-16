import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../utils/constants.dart';
import '../utils/theme.dart';

/// Line chart of scores (0-10). Blue-to-violet gradient line, dots with value
/// labels (when there are 8 points or fewer) and an animated draw.
class ProgressLineChart extends StatefulWidget {
  final List<double> values;
  final List<String> labels;
  final double height;
  final double maxY;

  const ProgressLineChart({
    super.key,
    required this.values,
    required this.labels,
    this.height = 220,
    this.maxY = 10,
  });

  @override
  State<ProgressLineChart> createState() => _ProgressLineChartState();
}

class _ProgressLineChartState extends State<ProgressLineChart> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.values.length;
    final spots = [
      for (int i = 0; i < n; i++) FlSpot(i.toDouble(), _show ? widget.values[i] : 0),
    ];
    final bar = LineChartBarData(
      spots: spots,
      isCurved: true,
      curveSmoothness: 0.25,
      barWidth: 4,
      gradient: const LinearGradient(colors: [AppColors.primary, AppColors.secondary]),
      dotData: FlDotData(
        show: true,
        getDotPainter: (s, p, b, i) => FlDotCirclePainter(
          radius: 4.5,
          color: Colors.white,
          strokeWidth: 2.5,
          strokeColor: AppColors.secondary,
        ),
      ),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.secondary.o(0.22), AppColors.secondary.o(0.0)],
        ),
      ),
    );

    final labelEvery = (n / 5).ceil().clamp(1, 100);
    final showValueLabels = n <= 8 && _show;

    return SizedBox(
      height: widget.height,
      child: Padding(
        padding: const EdgeInsets.only(right: 12, top: 18),
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: n <= 1 ? 1 : (n - 1).toDouble(),
            minY: 0,
            maxY: widget.maxY,
            clipData: const FlClipData.none(),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: widget.maxY / 5,
              getDrawingHorizontalLine: (_) =>
                  FlLine(color: context.appBorder, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: widget.maxY / 5,
                  getTitlesWidget: (v, meta) => Text(
                    v.toStringAsFixed(0),
                    style: const TextStyle(fontSize: 11, color: AppColors.hint),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 26,
                  interval: 1,
                  getTitlesWidget: (v, meta) {
                    final i = v.round();
                    if ((v - i).abs() > 0.01 || i < 0 || i >= widget.labels.length) {
                      return const SizedBox.shrink();
                    }
                    if (i % labelEvery != 0) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(widget.labels[i],
                          style: const TextStyle(fontSize: 10.5, color: AppColors.hint)),
                    );
                  },
                ),
              ),
            ),
            lineBarsData: [bar],
            showingTooltipIndicators: showValueLabels
                ? [
                    for (int i = 0; i < n; i++)
                      ShowingTooltipIndicators([LineBarSpot(bar, 0, bar.spots[i])]),
                  ]
                : [],
            lineTouchData: LineTouchData(
              enabled: !showValueLabels,
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => Colors.transparent,
                tooltipPadding: EdgeInsets.zero,
                tooltipMargin: 6,
                getTooltipItems: (touched) => touched
                    .map((s) => LineTooltipItem(
                          s.y == s.y.roundToDouble()
                              ? s.y.toStringAsFixed(0)
                              : s.y.toStringAsFixed(1),
                          TextStyle(
                            color: context.headingColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ))
                    .toList(),
              ),
            ),
          ),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
        ),
      ),
    );
  }
}

/// Grouped bars: today (colored) vs previous average (gray).
class CompareBarChart extends StatefulWidget {
  final List<String> labels;
  final List<double> today;
  final List<double> previous;
  final List<Color> todayColors;
  final double height;

  const CompareBarChart({
    super.key,
    required this.labels,
    required this.today,
    required this.previous,
    this.todayColors = const [AppColors.primary, AppColors.secondary, AppColors.orange],
    this.height = 200,
  });

  @override
  State<CompareBarChart> createState() => _CompareBarChartState();
}

class _CompareBarChartState extends State<CompareBarChart> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final groups = <BarChartGroupData>[];
    for (int i = 0; i < widget.labels.length; i++) {
      groups.add(BarChartGroupData(
        x: i,
        barsSpace: 6,
        barRods: [
          BarChartRodData(
            toY: _show ? widget.today[i] : 0,
            width: 18,
            color: widget.todayColors[i % widget.todayColors.length],
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
          BarChartRodData(
            toY: _show ? widget.previous[i] : 0,
            width: 18,
            color: const Color(0xFFCBD5E1),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          ),
        ],
      ));
    }

    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: BarChart(
            BarChartData(
              maxY: 10,
              minY: 0,
              alignment: BarChartAlignment.spaceAround,
              barGroups: groups,
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: 2,
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: context.appBorder, strokeWidth: 1),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    interval: 2,
                    getTitlesWidget: (v, m) => Text(v.toStringAsFixed(0),
                        style: const TextStyle(fontSize: 11, color: AppColors.hint)),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (v, m) {
                      final i = v.toInt();
                      if (i < 0 || i >= widget.labels.length) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(widget.labels[i],
                            style: TextStyle(fontSize: 11.5, color: context.subColor)),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(enabled: false),
            ),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _legend(AppColors.primary, 'Today'),
            const SizedBox(width: 18),
            _legend(const Color(0xFFCBD5E1), 'Previous average'),
          ],
        ),
      ],
    );
  }

  Widget _legend(Color c, String text) => Row(
        children: [
          Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 12, color: AppColors.hint)),
        ],
      );
}
