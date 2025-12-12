import 'package:flutter/material.dart';
import '../services/analytics_service.dart';

class SalesTrendReport extends StatefulWidget {
  final int days;
  const SalesTrendReport({Key? key, required this.days}) : super(key: key);

  @override
  State<SalesTrendReport> createState() => _SalesTrendReportState();
}

class _SalesTrendReportState extends State<SalesTrendReport> {
  final AnalyticsService _analytics = AnalyticsService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sales Trend')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<SalesTrend>(
          future: _analytics.getSalesTrend(days: widget.days, period: TrendPeriod.daily),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData) {
              return Center(child: Text('No data', style: TextStyle(color: Colors.grey[600])));
            }
            final trend = snapshot.data!;
            return Column(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Revenue', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        Text(
                          '₹${(trend.totalRevenue / 100).toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                const Text('Avg/Day', style: TextStyle(color: Colors.grey, fontSize: 11)),
                                Text('₹${(trend.averageRevenue / 100).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Column(
                              children: [
                                const Text('Total Bills', style: TextStyle(color: Colors.grey, fontSize: 11)),
                                Text(trend.billCount.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Column(
                              children: [
                                const Text('Days', style: TextStyle(color: Colors.grey, fontSize: 11)),
                                Text(widget.days.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Daily Revenue', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: trend.dailyMetrics.length,
                  itemBuilder: (context, index) {
                    final metric = trend.dailyMetrics[index];
                    final maxRevenue = trend.dailyMetrics.fold<int>(0, (max, m) => m.totalRevenue > max ? m.totalRevenue : max);
                    final percentage = maxRevenue > 0 ? (metric.totalRevenue / maxRevenue) : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(metric.label, style: const TextStyle(fontSize: 12)),
                              Text('₹${(metric.totalRevenue / 100).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: percentage.toDouble(),
                              minHeight: 8,
                              backgroundColor: Colors.grey[300],
                              valueColor: const AlwaysStoppedAnimation(Colors.blue),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
