import 'package:flutter/material.dart';
import '../services/analytics_service.dart';
import '../services/pdf_export_service.dart';
import 'top_sellers_report.dart';
import 'slow_moving_report.dart';
import 'sales_trend_report.dart';
import 'profit_insights_report.dart';
import 'category_performance_report.dart';
import 'reorder_suggestions_screen.dart';
import 'transaction_history_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final AnalyticsService _analytics = AnalyticsService();
  late int selectedDays;
  int todayRevenue = 0;
  int lowStockCount = 0;
  String topSeller = 'Loading...';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    selectedDays = 30;
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => isLoading = true);

    try {
      // Today's revenue
      final trend =
          await _analytics.getSalesTrend(days: 1, period: TrendPeriod.daily);
      todayRevenue = trend.totalRevenue;

      // Low stock count
      final stock = await _analytics.getStockSummary();
      lowStockCount = stock.lowStockCount;

      // Top seller
      final topSellers = await _analytics.getTopSellingProducts(
        days: 1,
        sortBy: SortBy.quantity,
      );
      topSeller = topSellers.isNotEmpty
          ? '${topSellers.first.name} (${topSellers.first.quantitySold.toStringAsFixed(1)} ${topSellers.first.unit})'
          : 'No sales today';
    } catch (e) {
      print('Error loading dashboard: $e');
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Reports'),
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Period selector
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Select Period',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _periodButton('7 days', 7),
                              const SizedBox(width: 8),
                              _periodButton('30 days', 30),
                              const SizedBox(width: 8),
                              _periodButton('90 days', 90),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Quick metrics
                  const Text(
                    'Today Overview',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _metricCard(
                          title: 'Today Revenue',
                          value: '₹${(todayRevenue / 100).toStringAsFixed(0)}',
                          icon: Icons.trending_up,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _metricCard(
                          title: 'Low Stock Items',
                          value: lowStockCount.toString(),
                          icon: Icons.warning,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(Icons.shopping_bag,
                              color: Colors.blue, size: 32),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Top Seller Today',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.grey),
                                ),
                                Text(
                                  topSeller,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Reports list
                  const Text(
                    'Reports',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  _reportCard(
                    title: '📊 Top-Selling Products',
                    description: 'View best performers by quantity or revenue',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TopSellersReport(days: selectedDays),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _reportCard(
                    title: '🚨 Slow-Moving & Dead Stock',
                    description: 'Identify items to discount or remove',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SlowMovingReport(days: selectedDays),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _reportCard(
                    title: '📈 Sales Trend',
                    description: 'Daily/weekly revenue and bill trends',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SalesTrendReport(days: selectedDays),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _reportCard(
                    title: '💰 Profit Insights',
                    description:
                        'Most profitable products (if cost price available)',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ProfitInsightsReport(days: selectedDays),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _reportCard(
                    title: '🏷️ Category Performance',
                    description: 'Sales by category with seasonal compare',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            CategoryPerformanceReport(days: selectedDays),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _reportCard(
                    title: '📜 Transaction History',
                    description: 'View and manage past sales records',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TransactionHistoryScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _reportCard(
                    title: '🛒 Reorder Suggestions',
                    description: 'Smart reorder list based on daily usage',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ReorderSuggestionsScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // One-click export button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _exportPDF,
                      icon: const Icon(Icons.download),
                      label: const Text('Export Summary PDF'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }

  Widget _periodButton(String label, int days) {
    final isSelected = selectedDays == days;
    return Expanded(
      child: OutlinedButton(
        onPressed: () {
          setState(() => selectedDays = days);
          _loadDashboard();
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: isSelected ? Colors.blue : Colors.transparent,
          side: BorderSide(
            color: isSelected ? Colors.blue : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _metricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reportCard({
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(description, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  Future<void> _exportPDF() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Generating PDF...')),
      );

      final pdfService = PdfExportService(_analytics);
      final periodLabel = '$selectedDays days';
      await pdfService.generateAndShareReport(
        days: selectedDays,
        period: periodLabel,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }
}
