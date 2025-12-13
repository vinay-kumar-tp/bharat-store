import 'package:flutter/material.dart';
import '../services/analytics_service.dart';

class ProfitInsightsReport extends StatefulWidget {
  final int days;
  const ProfitInsightsReport({super.key, required this.days});

  @override
  State<ProfitInsightsReport> createState() => _ProfitInsightsReportState();
}

class _ProfitInsightsReportState extends State<ProfitInsightsReport> {
  final AnalyticsService _analytics = AnalyticsService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profit Insights')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<List<ProfitMetric>>(
          future: _analytics.getProfitInsights(days: widget.days),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text('No profit data (add cost prices)',
                      style: TextStyle(color: Colors.grey[600])),
                ),
              );
            }
            final items = snapshot.data!.take(10).toList();
            final totalProfit =
                items.fold<int>(0, (sum, m) => sum + m.estimatedProfit);
            return Column(
              children: [
                Card(
                  color: Colors.green[50],
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Estimated Profit',
                            style: TextStyle(color: Colors.grey, fontSize: 12)),
                        Text(
                          '₹${(totalProfit / 100).toStringAsFixed(0)}',
                          style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.green),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Top Profit Makers',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final margin = item.totalRevenue > 0
                        ? ((item.estimatedProfit / item.totalRevenue) * 100)
                        : 0;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(
                                      color: Colors.green,
                                      shape: BoxShape.circle),
                                  child: Center(
                                    child: Text('${index + 1}',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: Text(item.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600))),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Profit',
                                        style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 11)),
                                    Text(
                                        '₹${(item.estimatedProfit / 100).toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green)),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('Margin',
                                        style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 11)),
                                    Text('${margin.toStringAsFixed(0)}%',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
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
