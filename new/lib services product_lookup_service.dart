import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:openfoodfacts/openfoodfacts.dart';
import '../models/product.dart';
import 'database_service.dart';

class ProductLookupService {
  final DatabaseService _db = DatabaseService();
  final http.Client _httpClient = http.Client();

  static const String openFoodFactsUrl =
      'https://world.openfoodfacts.org/api/v0/product';
  static const String upcSearchUrl = 'https://api.upcitemdb.com/prod/trial/lookup';

  ProductLookupService() {
    // Configure OpenFoodFacts
    OpenFoodAPIConfiguration.userAgent = UserAgent(name: 'Khatabook');
    OpenFoodAPIConfiguration.globalLanguages = [
      OpenFoodFactsLanguage.ENGLISH,
    ];
  }

  /// Main lookup function - uses layered approach
  /// Returns Product if found, null otherwise
  Future<Product?> lookupProduct(String barcode) async {
    try {
      // 1. Check local database first (instant, no network)
      final localProduct = _db.getProductByBarcode(barcode);
      if (localProduct != null) {
        print('[Lookup] Found in local DB: ${localProduct.name}');
        return localProduct;
      }

      print('[Lookup] Barcode not in local DB, querying APIs...');

      // 2. Try OpenFoodFacts (best for food products)
      final offProduct = await _lookupOpenFoodFacts(barcode);
      if (offProduct != null) {
        print('[Lookup] Found on OpenFoodFacts: ${offProduct.name}');
        // Cache it locally for future scans
        await _db.saveProduct(offProduct);
        return offProduct;
      }

      // 3. Try UPC/EAN public search
      final upcProduct = await _lookupUpcSearch(barcode);
      if (upcProduct != null) {
        print('[Lookup] Found on UPC Search: ${upcProduct.name}');
        // Cache it locally
        await _db.saveProduct(upcProduct);
        return upcProduct;
      }

      print('[Lookup] Not found in any API - returning null for manual entry');
      return null;
    } catch (e) {
      print('[Lookup Error] $e');
      return null;
    }
  }

  /// OpenFoodFacts lookup - best for packaged food & drink
  Future<Product?> _lookupOpenFoodFacts(String barcode) async {
    try {
      print('[OpenFoodFacts] Querying barcode: $barcode');

      final product = await OpenFoodAPIClient.getProduct(
        ProductQueryConfiguration(
          barcode: barcode,
          language: OpenFoodFactsLanguage.ENGLISH,
          cc: OpenFoodFactsCountry.INDIA,
        ),
      );

      if (product != null && product.barcode != null) {
        return _convertOpenFoodFactsProduct(product);
      }

      print('[OpenFoodFacts] Product not found');
      return null;
    } catch (e) {
      print('[OpenFoodFacts Error] $e');
      return null;
    }
  }

  /// Convert OpenFoodFacts Product to local Product model
  Product _convertOpenFoodFactsProduct(openfoodfacts.Product offProduct) {
    // Get primary image URL if available
    final images = <String>[];
    if (offProduct.imageUrl != null) {
      images.add(offProduct.imageUrl!);
    }
    if (offProduct.imageFrontUrl != null) {
      images.add(offProduct.imageFrontUrl!);
    }

    // Extract quantity/unit from packaging
    String unit = 'pcs';
    if (offProduct.packaging != null && offProduct.packaging!.isNotEmpty) {
      // Try to extract unit from packaging data
      final packaging = offProduct.packaging!.first;
      unit = packaging.quantityPerUnit?.toString() ?? 'pcs';
    }

    // Default price - typically not in OpenFoodFacts, will be set manually
    const defaultPrice = 0; // User must set this manually

    return Product(
      barcode: offProduct.barcode ?? '',
      name: offProduct.name ?? 'Unknown Product',
      brand: offProduct.brands ?? 'Unknown Brand',
      description: offProduct.genericName ?? offProduct.categories ?? '',
      unit: unit,
      defaultPrice: defaultPrice,
      quantityInStock: 0, // User sets this
      source: ProductSource.openFoodFacts,
      images: images,
      ingredients: offProduct.ingredientsText,
      nutritionScore: offProduct.nutriscore,
      ecoScore: offProduct.ecoscore,
    );
  }

  /// UPC Search API - free tier, limited requests
  /// Best for non-food consumer goods
  Future<Product?> _lookupUpcSearch(String barcode) async {
    try {
      print('[UPC Search] Querying barcode: $barcode');

      final queryParams = {
        'barcode': barcode,
      };

      final response = await _httpClient
          .get(Uri.parse(upcSearchUrl).replace(queryParameters: queryParams))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Check if items found
        if (data['ok'] == true && data['items'] != null && data['items'].isNotEmpty) {
          final item = data['items'][0];
          return _convertUpcSearchProduct(item, barcode);
        }
      }

      print('[UPC Search] Product not found or API error');
      return null;
    } catch (e) {
      print('[UPC Search Error] $e');
      return null;
    }
  }

  /// Convert UPC Search result to local Product
  Product _convertUpcSearchProduct(Map<String, dynamic> item, String barcode) {
    return Product(
      barcode: barcode,
      name: item['title'] ?? 'Unknown Product',
      brand: item['brand'] ?? 'Unknown Brand',
      description: item['description'] ?? '',
      unit: 'pcs',
      defaultPrice: 0, // User sets this
      quantityInStock: 0,
      source: ProductSource.upcSearch,
      images: item['images'] != null ? List<String>.from(item['images']) : [],
    );
  }

  /// Manual product creation (fallback when APIs don't find anything)
  Product createManualProduct({
    required String barcode,
    required String name,
    String? brand,
    String? description,
    required String unit,
    required int defaultPrice,
    required double quantityInStock,
    List<String>? images,
    double? taxRate,
  }) {
    return Product(
      barcode: barcode,
      name: name,
      brand: brand,
      description: description,
      unit: unit,
      defaultPrice: defaultPrice,
      quantityInStock: quantityInStock,
      images: images ?? [],
      source: ProductSource.manual,
      taxRate: taxRate,
    );
  }

  /// Refresh product info from API (user-initiated)
  Future<Product?> refreshProductInfo(Product product) async {
    try {
      print('[Refresh] Refreshing product: ${product.barcode}');

      // Query fresh data
      final updatedProduct = await lookupProduct(product.barcode);

      if (updatedProduct != null) {
        // Merge with existing product (keep local modifications like price/stock)
        final merged = updatedProduct.copyWith(
          id: product.id,
          defaultPrice: product.defaultPrice,
          quantityInStock: product.quantityInStock,
          createdAt: product.createdAt,
          updatedAt: DateTime.now(),
        );

        await _db.saveProduct(merged);
        return merged;
      }

      return null;
    } catch (e) {
      print('[Refresh Error] $e');
      return null;
    }
  }

  /// Check if product exists in any database
  Future<bool> productExists(String barcode) async {
    return _db.getProductByBarcode(barcode) != null;
  }

  /// Get product suggestions by partial barcode (for manual entry corrections)
  List<Product> getSuggestionsByPartialBarcode(String partial) {
    return _db.getAllProducts()
        .where((p) => p.barcode.contains(partial))
        .take(5)
        .toList();
  }
}
