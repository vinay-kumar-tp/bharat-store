import 'package:flutter/material.dart';
import '../services/analytics_service.dart';

class CategoryPerformanceReport extends StatefulWidget {
  final int days;
  const CategoryPerformanceReport({super.key, required this.days});

  @override
  State<CategoryPerformanceReport> createState() =>
      _CategoryPerformanceReportState();
}

class _CategoryPerformanceReportState extends State<CategoryPerformanceReport> {
  final AnalyticsService _analytics = AnalyticsService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Category Performance')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<CategoryPerformance>(
          future: _analytics.getCategoryPerformance(days: widget.days),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.categories.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text('No category data',
                      style: TextStyle(color: Colors.grey[600])),
                ),
              );
            }
            final categoryPerformance = snapshot.data!;
            final items = categoryPerformance.categories;
            final maxRevenue = items.isNotEmpty ? items.first.totalRevenue : 1;
            return Column(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Revenue by Category',
                            style: TextStyle(color: Colors.grey, fontSize: 12)),
                        Text(
                          '₹${(categoryPerformance.totalRevenue / 100).toStringAsFixed(0)}',
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text('${items.length} categories',
                            style: TextStyle(color: Colors.grey[600])),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Revenue Distribution',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final percentage = maxRevenue > 0
                        ? (item.totalRevenue / maxRevenue * 100)
                        : 0;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                    child: Text(item.category,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600))),
                                Text(
                                    '₹${(item.totalRevenue / 100).toStringAsFixed(0)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: percentage / 100,
                                minHeight: 8,
                                valueColor: AlwaysStoppedAnimation(
                                    _getColorForIndex(index)),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                    '${percentage.toStringAsFixed(1)}% of revenue',
                                    style: TextStyle(
                                        color: Colors.grey[600], fontSize: 12)),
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

  Color _getColorForIndex(int index) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.red,
      Colors.purple
    ];
    return colors[index % colors.length];
  }
}
