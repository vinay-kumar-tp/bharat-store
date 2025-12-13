import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import '../models/product.dart';
import 'database_service.dart';

class ExportService {
  final DatabaseService _db = DatabaseService();

  /// Export products to CSV
  Future<String> exportProductsToCSV() async {
    try {
      final products = _db.getAllProducts();

      // Prepare CSV rows
      final List<List<dynamic>> rows = [
        [
          'Barcode',
          'Name',
          'Brand',
          'Unit',
          'Price (₹)',
          'Stock',
          'Source',
          'Created'
        ],
      ];

      for (var product in products) {
        rows.add([
          product.barcode,
          product.name,
          product.brand ?? '',
          product.unit,
          (product.defaultPrice / 100).toStringAsFixed(2),
          product.quantityInStock.toStringAsFixed(2),
          _getSourceLabel(product.source),
          product.createdAt.toString(),
        ]);
      }

      // Convert to CSV
      final csvData = const ListToCsvConverter().convert(rows);

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'products_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File('${directory.path}/$fileName');

      await file.writeAsString(csvData);

      return file.path;
    } catch (e) {
      throw Exception('Failed to export products: $e');
    }
  }

  /// Export transactions to CSV
  Future<String> exportTransactionsToCSV(
      {DateTime? startDate, DateTime? endDate}) async {
    try {
      final transactions = startDate != null && endDate != null
          ? _db.getTransactionsByDateRange(startDate, endDate)
          : _db.getAllTransactions();

      final List<List<dynamic>> rows = [
        ['Date', 'Items', 'Total (₹)', 'Tax (₹)', 'Net (₹)', 'Transaction ID'],
      ];

      for (var transaction in transactions) {
        rows.add([
          transaction.timestamp.toString(),
          transaction.items.length,
          (transaction.totalAmount / 100).toStringAsFixed(2),
          (transaction.taxAmount / 100).toStringAsFixed(2),
          ((transaction.totalAmount - transaction.taxAmount) / 100)
              .toStringAsFixed(2),
          transaction.id,
        ]);
      }

      final csvData = const ListToCsvConverter().convert(rows);

      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'transactions_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File('${directory.path}/$fileName');

      await file.writeAsString(csvData);

      return file.path;
    } catch (e) {
      throw Exception('Failed to export transactions: $e');
    }
  }

  /// Import products from CSV
  Future<void> importProductsFromCSV(String filePath) async {
    try {
      final file = File(filePath);
      final contents = await file.readAsString();

      final rows = const CsvToListConverter().convert(contents);

      // Skip header row
      for (int i = 1; i < rows.length; i++) {
        final row = rows[i];

        final product = Product(
          barcode: row[0].toString(),
          name: row[1].toString(),
          brand: row[2].toString().isEmpty ? null : row[2].toString(),
          unit: row[3].toString(),
          defaultPrice: (double.parse(row[4].toString()) * 100).toInt(),
          quantityInStock: double.parse(row[5].toString()),
          source: ProductSource.manual,
        );

        // Check if already exists
        final existing = _db.getProductByBarcode(product.barcode);
        if (existing == null) {
          await _db.saveProduct(product);
        }
      }
    } catch (e) {
      throw Exception('Failed to import products: $e');
    }
  }

  /// Create backup (products + transactions)
  Future<String> createBackup() async {
    try {
      final products = _db.getAllProducts();
      final transactions = _db.getAllTransactions();

      final backup = {
        'timestamp': DateTime.now().toIso8601String(),
        'products': products.map((p) => p.toJson()).toList(),
        'transactions': transactions
            .map((t) => {
                  'id': t.id,
                  'totalAmount': t.totalAmount,
                  'taxAmount': t.taxAmount,
                  'timestamp': t.timestamp.toIso8601String(),
                })
            .toList(),
      };

      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'backup_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File('${directory.path}/$fileName');

      // You would use json_serializable here in production
      // For now, using basic toJson conversion
      await file.writeAsString(backup.toString());

      return file.path;
    } catch (e) {
      throw Exception('Failed to create backup: $e');
    }
  }

  String _getSourceLabel(ProductSource source) {
    switch (source) {
      case ProductSource.local:
        return 'Local';
      case ProductSource.openFoodFacts:
        return 'OpenFoodFacts';
      case ProductSource.upcSearch:
        return 'UPC Search';
      case ProductSource.manual:
        return 'Manual';
    }
  }
}
