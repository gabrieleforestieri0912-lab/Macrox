import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/colors.dart';

class WeeklyBarChart extends StatelessWidget {
  final List<double> data;
  final double goal;

  const WeeklyBarChart({super.key, required this.data, required this.goal});

  static const List<String> _weekLabels = [
    'Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab', 'Dom',
  ];

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().weekday;
    final todayIdx = today == DateTime.sunday ? 6 : today - 1;
    final maxVal = data.reduce((a, b) => a > b ? a : b);
    final chartMax = maxVal > goal ? maxVal * 1.2 : goal * 1.2;
    final effectiveMax = chartMax <= 0 ? 100.0 : chartMax;

    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: effectiveMax,
          minY: 0,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${rod.toY.round()} kcal',
                  const TextStyle(color: AppColors.white, fontWeight: FontWeight.w600),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= _weekLabels.length) {
                    return const SizedBox.shrink();
                  }
                  final isToday = index == todayIdx;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _weekLabels[index],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                        color: isToday ? AppColors.blue : AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(data.length, (i) {
            final value = data[i];
            final overGoal = value > goal;
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: value,
                  width: 16,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                  color: overGoal
                      ? AppColors.orange
                      : i == todayIdx
                          ? AppColors.blue
                          : AppColors.blueLight,
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class MacroPieChart extends StatelessWidget {
  final double protein;
  final double carbs;
  final double fat;

  const MacroPieChart({
    super.key,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  @override
  Widget build(BuildContext context) {
    final total = protein + carbs + fat;

    if (total <= 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Nessun dato',
            style: TextStyle(fontSize: 14, color: AppColors.textHint),
          ),
        ),
      );
    }

    final segments = [
      _Segment(protein, AppColors.blue, 'Proteine'),
      _Segment(carbs, AppColors.orange, 'Carboidrati'),
      _Segment(fat, AppColors.purple, 'Grassi'),
    ];

    return Row(
      children: [
        SizedBox(
          width: 120,
          height: 120,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 30,
              startDegreeOffset: -90,
              sections: segments
                  .where((s) => s.value > 0)
                  .map((s) => PieChartSectionData(
                        value: s.value,
                        color: s.color,
                        radius: 44,
                        showTitle: false,
                      ))
                  .toList(),
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            children: segments.map((s) {
              final pct = total > 0 ? (s.value / total * 100) : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: s.color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.label,
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ),
                    Text(
                      '${s.value.toInt()}g',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${pct.round()}%',
                      style: const TextStyle(fontSize: 11, color: AppColors.textHint),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _Segment {
  final double value;
  final Color color;
  final String label;

  const _Segment(this.value, this.color, this.label);
}

class WeightLineChart extends StatelessWidget {
  final List<double> weights;
  final List<String> dates;

  const WeightLineChart({super.key, required this.weights, required this.dates});

  @override
  Widget build(BuildContext context) {
    if (weights.length < 2) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Aggiungi almeno due pesi\nper vedere il grafico',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textHint, height: 1.5),
          ),
        ),
      );
    }

    final min = weights.reduce((a, b) => a < b ? a : b);
    final max = weights.reduce((a, b) => a > b ? a : b);
    final range = (max - min).abs() < 1 ? 1.0 : max - min;
    final spots = List.generate(weights.length, (i) => FlSpot(i.toDouble(), weights[i]));

    return SizedBox(
      height: 140,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (weights.length - 1).toDouble(),
          minY: min - range * 0.1,
          maxY: max + range * 0.1,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: (range / 3).clamp(0.5, double.infinity).toDouble(),
            getDrawingHorizontalLine: (value) =>
                FlLine(color: AppColors.divider, strokeWidth: 1),
          ),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) {
                return touchedSpots
                    .map((spot) => LineTooltipItem(
                          '${spot.y.toStringAsFixed(1)} kg',
                          const TextStyle(color: AppColors.white, fontWeight: FontWeight.w600),
                        ))
                    .toList();
              },
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.35,
              barWidth: 3,
              isStrokeCapRound: true,
              gradient: const LinearGradient(colors: [AppColors.blue, AppColors.purple]),
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, xPercentage, bar, index) {
                  return FlDotCirclePainter(
                    radius: 4,
                    color: AppColors.blue,
                    strokeWidth: 2,
                    strokeColor: AppColors.white,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
