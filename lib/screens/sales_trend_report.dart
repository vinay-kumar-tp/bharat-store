import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../services/analytics_service.dart';

class SalesTrendReport extends StatefulWidget {
  final int days;
  const SalesTrendReport({super.key, required this.days});

  @override
  State<SalesTrendReport> createState() => _SalesTrendReportState();
}

class _SalesTrendReportState extends State<SalesTrendReport> {
  final AnalyticsService _analytics = AnalyticsService();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Sales Trend')),
      body: FutureBuilder<SalesTrend>(
        future: _analytics.getSalesTrend(
            days: widget.days, period: TrendPeriod.daily),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text('No data'));
          }

          final trend = snapshot.data!;
          // Prepare data for chart
          // We only take the last 7 items if list is long to avoid overcrowding the bar chart
          final metricsToShow = trend.dailyMetrics.length > 10
              ? trend.dailyMetrics.sublist(trend.dailyMetrics.length - 10)
              : trend.dailyMetrics;

          final maxRevenue = metricsToShow.fold<int>(
              0, (max, m) => m.totalRevenue > max ? m.totalRevenue : max);

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Summary Card
                Card(
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Revenue',
                            style: theme.textTheme.labelMedium),
                        const SizedBox(height: 4),
                        Text(
                          '₹${(trend.totalRevenue / 100).toStringAsFixed(0)}',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Chart Section
                Text('Revenue Trend (Last ${metricsToShow.length} Days)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 16),
                Expanded(
                  child: Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.grey.withOpacity(0.2))),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: (maxRevenue * 1.2).toDouble(),
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipItem:
                                  (group, groupIndex, rod, rodIndex) {
                                return BarTooltipItem(
                                  '${metricsToShow[group.x.toInt()].label}\n',
                                  const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold),
                                  children: [
                                    TextSpan(
                                      text:
                                          '₹${(rod.toY / 100).toStringAsFixed(0)}',
                                      style:
                                          const TextStyle(color: Colors.yellow),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget:
                                    (double value, TitleMeta meta) {
                                  if (value < 0 ||
                                      value >= metricsToShow.length) {
                                    return const SizedBox();
                                  }
                                  // Show simple label (e.g. "12 Dec")
                                  // Taking first 3 chars or splitting
                                  final label = metricsToShow[value.toInt()]
                                      .label
                                      .split(' ')[0];
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(label,
                                        style: const TextStyle(fontSize: 10)),
                                  );
                                },
                              ),
                            ),
                            leftTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                          ),
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: false),
                          barGroups: metricsToShow.asMap().entries.map((entry) {
                            return BarChartGroupData(
                              x: entry.key,
                              barRods: [
                                BarChartRodData(
                                  toY: entry.value.totalRevenue.toDouble(),
                                  color: theme.colorScheme.primary,
                                  width: 16,
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4)),
                                  backDrawRodData: BackgroundBarChartRodData(
                                    show: true,
                                    toY: (maxRevenue * 1.2).toDouble(),
                                    color: theme.colorScheme.surface,
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
