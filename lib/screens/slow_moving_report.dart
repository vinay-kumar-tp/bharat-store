import 'package:flutter/material.dart';
import '../services/analytics_service.dart';

class SlowMovingReport extends StatefulWidget {
  final int days;
  const SlowMovingReport({super.key, required this.days});

  @override
  State<SlowMovingReport> createState() => _SlowMovingReportState();
}

class _SlowMovingReportState extends State<SlowMovingReport> {
  final AnalyticsService _analytics = AnalyticsService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Slow-Moving & Dead Stock')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<List<SlowMovingProduct>>(
          future: _analytics.getSlowMovingStock(days: widget.days),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text('No slow-moving items found',
                      style: TextStyle(color: Colors.grey[600])),
                ),
              );
            }
            final items = snapshot.data!;
            return Column(
              children: [
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Card(
                      color: item.isDead ? Colors.red[50] : Colors.yellow[50],
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: item.isDead
                                        ? Colors.red
                                        : Colors.orange,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    item.isDead ? 'DEAD STOCK' : 'SLOW-MOVING',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    item.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _metric('Stock',
                                    '${item.currentStock.toStringAsFixed(1)} ${item.unit}'),
                                _metric('Sold (${widget.days}d)',
                                    item.soldInPeriod.toStringAsFixed(1)),
                                _metric('No Sale',
                                    '${item.daysSinceLastSale} days'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    children: [
                      const Icon(Icons.info, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Consider discounting or returning to supplier. Red items have 0 sales.',
                          style: TextStyle(
                              color: Colors.orange[900], fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _metric(String label, String value) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 11)),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
      ],
    );
  }
}
