import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../services/database_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({Key? key}) : super(key: key);

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final DatabaseService _db = DatabaseService();

  DateTimeRange? _selectedDateRange;
  late DateTime _defaultStartDate;
  late DateTime _defaultEndDate;

  @override
  void initState() {
    super.initState();
    _defaultEndDate = DateTime.now();
    _defaultStartDate = _defaultEndDate.subtract(const Duration(days: 30));
    _selectedDateRange = DateTimeRange(start: _defaultStartDate, end: _defaultEndDate);
  }

  Future<void> _selectDateRange() async {
    final newRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
    );

    if (newRange != null) {
      setState(() => _selectedDateRange = newRange);
    }
  }

  @override
  Widget build(BuildContext context) {
    final transactions = _selectedDateRange != null
        ? _db.getTransactionsByDateRange(
            _selectedDateRange!.start,
            _selectedDateRange!.end.add(const Duration(days: 1)),
          )
        : _db.getAllTransactions();

    // Calculate metrics
    int totalSales = 0;
    int totalTax = 0;
    int totalItems = 0;
    Map<String, int> topProducts = {};

    for (var transaction in transactions) {
      totalSales += transaction.totalAmount;
      totalTax += transaction.taxAmount;
      totalItems += transaction.items.length;

      for (var item in transaction.items) {
        topProducts.update(
          item.productId,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }

    // Sort top products
    final sortedTopProducts = topProducts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date range selector
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Date Range',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        TextButton.icon(
                          onPressed: _selectDateRange,
                          icon: const Icon(Icons.calendar_today),
                          label: const Text('Change'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${DateFormat('MMM d, y').format(_selectedDateRange!.start)} - '
                      '${DateFormat('MMM d, y').format(_selectedDateRange!.end)}',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Key metrics
            const Text(
              'Summary',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Total Sales',
                    '₹${(totalSales / 100).toStringAsFixed(2)}',
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    'Total Tax',
                    '₹${(totalTax / 100).toStringAsFixed(2)}',
                    Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Transactions',
                    transactions.length.toString(),
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    'Items Sold',
                    totalItems.toString(),
                    Colors.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Inventory metrics
            const Text(
              'Inventory Status',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _buildInventoryMetrics(),
            const SizedBox(height: 32),

            // Top products
            if (sortedTopProducts.isNotEmpty) ...[
              const Text(
                'Top Selling Products',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              _buildTopProductsList(sortedTopProducts),
            ],

            const SizedBox(height: 32),

            // Transaction list
            const Text(
              'Recent Transactions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (transactions.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    'No transactions found',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              )
            else
              _buildTransactionsList(transactions),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.trending_up, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryMetrics() {
    final allProducts = _db.getAllProducts();
    final inStock = allProducts.where((p) => p.quantityInStock > 0).length;
    final lowStock = allProducts.where((p) => p.quantityInStock < 5).length;
    final outOfStock = allProducts.where((p) => p.quantityInStock == 0).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInventoryMetric('In Stock', inStock.toString(), Colors.green),
                _buildInventoryMetric('Low Stock', lowStock.toString(), Colors.orange),
                _buildInventoryMetric('Out of Stock', outOfStock.toString(), Colors.red),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryMetric(String label, String value, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            value,
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildTopProductsList(List<MapEntry<String, int>> topProducts) {
    final products = _db.getAllProducts();

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: (topProducts.length > 5 ? 5 : topProducts.length),
      itemBuilder: (context, index) {
        final entry = topProducts[index];
        final product = products.firstWhere(
          (p) => p.id == entry.key,
          orElse: () => Product(
            barcode: 'unknown',
            name: 'Unknown Product',
            unit: 'pcs',
            defaultPrice: 0,
            quantityInStock: 0,
            source: ProductSource.manual,
          ),
        );

        return Card(
          child: ListTile(
            leading: Text(
              '${index + 1}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            title: Text(product.name),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${entry.value} sold',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTransactionsList(List<Transaction> transactions) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: (transactions.length > 10 ? 10 : transactions.length),
      itemBuilder: (context, index) {
        final transaction = transactions[index];
        return Card(
          child: ListTile(
            title: Text('${transaction.items.length} items'),
            subtitle: Text(
              DateFormat('MMM d, h:mm a').format(transaction.timestamp),
            ),
            trailing: Text(
              transaction.displayTotal,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        );
      },
    );
  }
}
