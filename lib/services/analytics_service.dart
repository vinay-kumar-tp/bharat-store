import 'package:intl/intl.dart';
import '../models/product.dart';
import 'database_service.dart';

// Bill wrapper for analytics (uses Transaction internally)
// Bill wrapper for analytics (uses Transaction internally)
class Bill {
  final String id;
  final DateTime datetime;
  final List<BillItem> items;
  final int total;

  Bill({
    required this.id,
    required this.datetime,
    required this.items,
    required this.total,
  });

  factory Bill.fromTransaction(Transaction t) {
    return Bill(
      id: t.id,
      datetime: t.timestamp,
      items: t.items
          .map((ci) => BillItem(
              barcode: ci.productId,
              name: ci.productName ?? 'Unknown',
              qty: ci.quantity,
              lineTotal: ci.total))
          .toList(),
      total: t.totalAmount,
    );
  }
}

class BillItem {
  final String barcode;
  final String name;
  final double qty;
  final int lineTotal;

  BillItem(
      {required this.barcode,
      required this.name,
      required this.qty,
      required this.lineTotal});
}

class AnalyticsService {
  final DatabaseService _db = DatabaseService();

  List<Bill> _getAllBills() {
    final transactions = _db.getAllTransactions();
    return transactions.map((t) => Bill.fromTransaction(t)).toList();
  }

  // Top-selling products by quantity or revenue
  Future<List<ProductSaleMetric>> getTopSellingProducts({
    required int days,
    required SortBy sortBy,
  }) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    final bills =
        _getAllBills().where((b) => b.datetime.isAfter(cutoffDate)).toList();

    final productMetrics = <String, ProductSaleMetric>{};

    for (var bill in bills) {
      for (var item in bill.items) {
        final product = _db.getProductByBarcode(item.barcode);
        // Use live product data if available, otherwise use snapshot or defaults
        final name = product?.name ?? item.name;
        final category = product?.brand ?? 'Uncategorized';
        final unit = product?.unit ?? 'units';

        final metric = productMetrics.putIfAbsent(
          item.barcode,
          () => ProductSaleMetric(
            barcode: item.barcode,
            name: name,
            category: category,
            quantitySold: 0,
            totalRevenue: 0,
            unit: unit,
          ),
        );
        metric.quantitySold += item.qty;
        metric.totalRevenue += item.lineTotal;
      }
    }

    final metrics = productMetrics.values.toList();
    metrics.sort((a, b) {
      if (sortBy == SortBy.quantity) {
        return b.quantitySold.compareTo(a.quantitySold);
      } else {
        return b.totalRevenue.compareTo(a.totalRevenue);
      }
    });

    return metrics;
  }

  // Slow-moving and dead stock
  Future<List<SlowMovingProduct>> getSlowMovingStock({
    required int days,
  }) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    final bills =
        _getAllBills().where((b) => b.datetime.isAfter(cutoffDate)).toList();

    final productSales = <String, double>{};
    final lastSaleDate = <String, DateTime>{};

    for (var bill in bills) {
      for (var item in bill.items) {
        productSales.update(
          item.barcode,
          (qty) => qty + item.qty,
          ifAbsent: () => item.qty,
        );
        lastSaleDate[item.barcode] = bill.datetime;
      }
    }

    final slowMoving = <SlowMovingProduct>[];
    final allProducts = _db.getAllProducts();

    for (var product in allProducts) {
      final sold = productSales[product.barcode] ?? 0;
      final lastSale = lastSaleDate[product.barcode];
      final daysSinceLastSale = lastSale == null
          ? DateTime.now().difference(product.updatedAt).inDays
          : DateTime.now().difference(lastSale).inDays;

      // Dead stock: 0 sales in period and stock > 0
      final isDead = sold == 0 && product.quantityInStock > 0;
      // Slow-moving: less than 2 units/month average
      final isSlow =
          !isDead && (sold / (days / 30) < 2) && product.quantityInStock > 0;

      if (isDead || isSlow) {
        slowMoving.add(SlowMovingProduct(
          name: product.name,
          currentStock: product.quantityInStock,
          unit: product.unit,
          soldInPeriod: sold,
          daysSinceLastSale: daysSinceLastSale,
          isDead: isDead,
        ));
      }
    }

    slowMoving
        .sort((a, b) => b.daysSinceLastSale.compareTo(a.daysSinceLastSale));
    return slowMoving;
  }

  // Real-time stock levels
  Future<StockSummary> getStockSummary() async {
    final products = _db.getAllProducts();
    final lowStockItems = <Product>[];
    int totalSkus = products.length;

    for (var product in products) {
      if (product.quantityInStock <= 10) {
        // Low stock threshold
        lowStockItems.add(product);
      }
    }

    return StockSummary(
      totalSkus: totalSkus,
      lowStockCount: lowStockItems.length,
      lowStockItems: lowStockItems,
    );
  }

  // Daily/Weekly sales trend
  Future<SalesTrend> getSalesTrend({
    required int days,
    required TrendPeriod period,
  }) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    final bills =
        _getAllBills().where((b) => b.datetime.isAfter(cutoffDate)).toList();

    final dailyMetrics = <String, DailyMetric>{};
    final now = DateTime.now();

    // Initialize all days/weeks
    for (int i = days - 1; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final key = period == TrendPeriod.daily
          ? DateFormat('dd MMM').format(date)
          : 'Week of ${DateFormat('dd MMM').format(date)}';

      dailyMetrics.putIfAbsent(
        key,
        () => DailyMetric(
          label: key,
          totalRevenue: 0,
          billCount: 0,
        ),
      );
    }

    // Aggregate bills
    for (var bill in bills) {
      final key = period == TrendPeriod.daily
          ? DateFormat('dd MMM').format(bill.datetime)
          : 'Week of ${DateFormat('dd MMM').format(bill.datetime)}';

      if (dailyMetrics.containsKey(key)) {
        dailyMetrics[key]!.totalRevenue += bill.total;
        dailyMetrics[key]!.billCount += 1;
      }
    }

    final metrics = dailyMetrics.values.toList();
    final totalRevenue = metrics.fold<int>(0, (sum, m) => sum + m.totalRevenue);
    final avgRevenue = metrics.isNotEmpty ? totalRevenue ~/ metrics.length : 0;

    return SalesTrend(
      dailyMetrics: metrics,
      totalRevenue: totalRevenue,
      averageRevenue: avgRevenue,
      billCount: bills.length,
    );
  }

  // Profit insights
  Future<List<ProfitMetric>> getProfitInsights({
    required int days,
  }) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    final bills =
        _getAllBills().where((b) => b.datetime.isAfter(cutoffDate)).toList();

    final profitMetrics = <String, ProfitMetric>{};

    for (var bill in bills) {
      for (var item in bill.items) {
        final product = _db.getProductByBarcode(item.barcode);

        // Use live name or snapshot
        final name = product?.name ?? item.name;

        // Estimate cost as 65% of selling price (conservative estimate for retail)
        // If product missing, we assume same ratio
        final estimatedCost = (item.lineTotal * 0.65).toInt();
        final estimatedProfit = item.lineTotal - estimatedCost;

        final metric = profitMetrics.putIfAbsent(
          item.barcode,
          () => ProfitMetric(
            barcode: item.barcode,
            name: name,
            quantitySold: 0,
            totalRevenue: 0,
            estimatedCost: 0,
            estimatedProfit: 0,
          ),
        );
        metric.quantitySold += item.qty;
        metric.totalRevenue += item.lineTotal.toInt();
        metric.estimatedCost += estimatedCost;
        metric.estimatedProfit += estimatedProfit;
      }
    }

    final metrics = profitMetrics.values.toList();
    metrics.sort((a, b) => b.estimatedProfit.compareTo(a.estimatedProfit));

    return metrics;
  }

  // Category performance
  Future<CategoryPerformance> getCategoryPerformance({
    required int days,
  }) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    final bills =
        _getAllBills().where((b) => b.datetime.isAfter(cutoffDate)).toList();

    final categoryMetrics = <String, CategoryMetric>{};

    for (var bill in bills) {
      for (var item in bill.items) {
        final product = _db.getProductByBarcode(item.barcode);
        // Handle missing product category
        final category = product?.brand ?? 'Uncategorized';

        final metric = categoryMetrics.putIfAbsent(
          category,
          () => CategoryMetric(
            category: category,
            totalRevenue: 0,
            quantitySold: 0,
          ),
        );
        metric.totalRevenue += item.lineTotal;
        metric.quantitySold += item.qty;
      }
    }

    final totalRevenue =
        categoryMetrics.values.fold<int>(0, (sum, m) => sum + m.totalRevenue);

    for (var metric in categoryMetrics.values) {
      metric.percentOfTotal =
          totalRevenue > 0 ? (metric.totalRevenue / totalRevenue * 100) : 0;
    }

    final metrics = categoryMetrics.values.toList();
    metrics.sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));

    return CategoryPerformance(
      categories: metrics,
      totalRevenue: totalRevenue,
    );
  }

  // Reorder suggestions
  Future<List<ReorderSuggestion>> getReorderSuggestions() async {
    final products = _db.getAllProducts();
    final cutoffDate = DateTime.now().subtract(const Duration(days: 90));
    final recentBills =
        _getAllBills().where((b) => b.datetime.isAfter(cutoffDate)).toList();

    final suggestions = <ReorderSuggestion>[];

    for (var product in products) {
      if (product.quantityInStock <= 10) {
        // Low stock threshold
        // Calculate avg daily usage
        int totalQtyInPeriod = 0;
        for (var bill in recentBills) {
          for (var item in bill.items) {
            if (item.barcode == product.barcode) {
              totalQtyInPeriod += item.qty.toInt();
            }
          }
        }

        final avgDailyUsage =
            totalQtyInPeriod > 0 ? totalQtyInPeriod / 90 : 0.5;
        final reorderQty = (avgDailyUsage * 15).ceil(); // 15-day buffer

        suggestions.add(ReorderSuggestion(
          productName: product.name,
          currentStock: product.quantityInStock,
          unit: product.unit,
          recommendedQty: reorderQty > 0 ? reorderQty : 10,
          estimatedLeadDays: 3,
          reason: product.quantityInStock <= 0 ? 'Out of stock' : 'Low stock',
        ));
      }
    }

    return suggestions;
  }
}

// Models
class ProductSaleMetric {
  final String barcode;
  final String name;
  final String category;
  double quantitySold;
  int totalRevenue;
  final String unit;

  ProductSaleMetric({
    required this.barcode,
    required this.name,
    required this.category,
    required this.quantitySold,
    required this.totalRevenue,
    required this.unit,
  });
}

class SlowMovingProduct {
  final String name;
  final double currentStock;
  final String unit;
  final double soldInPeriod;
  final int daysSinceLastSale;
  final bool isDead;

  SlowMovingProduct({
    required this.name,
    required this.currentStock,
    required this.unit,
    required this.soldInPeriod,
    required this.daysSinceLastSale,
    required this.isDead,
  });
}

class StockSummary {
  final int totalSkus;
  final int lowStockCount;
  final List<Product> lowStockItems;

  StockSummary({
    required this.totalSkus,
    required this.lowStockCount,
    required this.lowStockItems,
  });
}

class DailyMetric {
  final String label;
  int totalRevenue;
  int billCount;

  DailyMetric({
    required this.label,
    required this.totalRevenue,
    required this.billCount,
  });
}

class SalesTrend {
  final List<DailyMetric> dailyMetrics;
  final int totalRevenue;
  final int averageRevenue;
  final int billCount;

  SalesTrend({
    required this.dailyMetrics,
    required this.totalRevenue,
    required this.averageRevenue,
    required this.billCount,
  });
}

class ProfitMetric {
  final String barcode;
  final String name;
  double quantitySold;
  int totalRevenue;
  int estimatedCost;
  int estimatedProfit;

  ProfitMetric({
    required this.barcode,
    required this.name,
    required this.quantitySold,
    required this.totalRevenue,
    required this.estimatedCost,
    required this.estimatedProfit,
  });
}

class CategoryMetric {
  final String category;
  int totalRevenue;
  double quantitySold;
  double percentOfTotal = 0;

  CategoryMetric({
    required this.category,
    required this.totalRevenue,
    required this.quantitySold,
  });
}

class CategoryPerformance {
  final List<CategoryMetric> categories;
  final int totalRevenue;

  CategoryPerformance({
    required this.categories,
    required this.totalRevenue,
  });
}

class ReorderSuggestion {
  final String productName;
  final double currentStock;
  final String unit;
  final int recommendedQty;
  final int estimatedLeadDays;
  final String reason;

  ReorderSuggestion({
    required this.productName,
    required this.currentStock,
    required this.unit,
    required this.recommendedQty,
    required this.estimatedLeadDays,
    required this.reason,
  });
}

enum SortBy { quantity, revenue }

enum TrendPeriod { daily, weekly }
