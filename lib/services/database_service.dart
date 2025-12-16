import 'package:hive_flutter/hive_flutter.dart';
import '../../models/product.dart';
import '../../models/bill.dart';
import '../../models/bill_item.dart';
import '../../models/store_profile.dart';
import 'sync_service.dart';

class DatabaseService {
  static const String productBoxName = 'products';
  static const String cartBoxName = 'cart';
  static const String transactionBoxName = 'transactions';
  static const String settingsBoxName = 'settings'; 
  static const String billsBoxName = 'bills'; 
  static const String profileBoxName = 'store_profile';

  late Box<Product> _productBox;
  late Box<CartItem> _cartBox;
  late Box<Transaction> _transactionBox;
  late Box _settingsBox;
  late Box<Bill> _billsBox;
  late Box<StoreProfile> _profileBox;
  late SyncService _sync;

  Box<Product> get productBox => _productBox;

  DatabaseService._();

  static final DatabaseService _instance = DatabaseService._();

  factory DatabaseService() => _instance;

  // Initialize Hive and open boxes
  Future<void> init() async {
    try {
      await Hive.initFlutter();

      // Register adapters 
      // Note: TransactionAdapter (Type 3) is replaced by BillAdapter (Type 3)
      // If you need legacy Transaction support, migrate data before this.
      
      if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(ProductAdapter());
      if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(ProductSourceAdapter());
      if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(CartItemAdapter());
      if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(TransactionAdapter());
      
      if (!Hive.isAdapterRegistered(6)) Hive.registerAdapter(BillAdapter());
      if (!Hive.isAdapterRegistered(7)) Hive.registerAdapter(BillItemAdapter());
      if (!Hive.isAdapterRegistered(8)) Hive.registerAdapter(StoreProfileAdapter());

      _productBox = await Hive.openBox<Product>(productBoxName);
      _cartBox = await Hive.openBox<CartItem>(cartBoxName);
      _transactionBox = await Hive.openBox<Transaction>(transactionBoxName); 
      _settingsBox = await Hive.openBox(settingsBoxName);
      
      _billsBox = await Hive.openBox<Bill>(billsBoxName);
      _profileBox = await Hive.openBox<StoreProfile>(profileBoxName);
      
      _sync = SyncService(this);
      await _sync.init();
      
    } catch (e) {
      throw Exception('Failed to initialize database: $e');
    }
  }

  // ============ SETTINGS & PROFILE OPERATIONS ============
  Future<void> saveStoreProfile(Map<String, dynamic> profile) async {
    await _settingsBox.put('store_profile', profile);
  }

  Map<String, dynamic>? getStoreProfile() {
    final data = _settingsBox.get('store_profile');
    if (data != null) {
      return Map<String, dynamic>.from(data);
    }
    return null;
  }

  Future<void> saveLanguage(String languageCode) async {
    await _settingsBox.put('language', languageCode);
  }

  String getLanguage() {
    return _settingsBox.get('language', defaultValue: 'en');
  }

  // ============ PRODUCT OPERATIONS ============

  /// Get product by barcode
  Product? getProductByBarcode(String barcode) {
    try {
      for (var product in _productBox.values) {
        if (product.barcode == barcode) {
          return product;
        }
      }
    } catch (e) {
      print('Error getting product by barcode: $e');
    }
    return null;
  }

  /// Get product by ID
  Product? getProductById(String id) {
    try {
      for (var product in _productBox.values) {
        if (product.id == id) {
          return product;
        }
      }
    } catch (e) {
      print('Error getting product by ID: $e');
    }
    return null;
  }

  /// Get all products
  List<Product> getAllProducts() {
    try {
      return _productBox.values.toList();
    } catch (e) {
      print('Error getting all products: $e');
      return [];
    }
  }

  /// Search products by name or brand (fuzzy match)
  List<Product> searchProducts(String query) {
    try {
      final lowerQuery = query.toLowerCase();
      return _productBox.values
          .where((p) =>
              p.name.toLowerCase().contains(lowerQuery) ||
              (p.brand?.toLowerCase().contains(lowerQuery) ?? false) ||
              p.barcode.contains(query))
          .toList();
    } catch (e) {
      print('Error searching products: $e');
      return [];
    }
  }

  /// Save or update product
  Future<Product> saveProduct(Product product) async {
    try {
      product.updatedAt = DateTime.now();
      await _productBox.put(product.id, product);
      await _sync.pushChanges(type: 'product', data: product);
      return product;
    } catch (e) {
      throw Exception('Failed to save product: $e');
    }
  }

  /// Delete product by ID
  Future<void> deleteProduct(String id) async {
    try {
      await _productBox.delete(id);
    } catch (e) {
      throw Exception('Failed to delete product: $e');
    }
  }

  /// Update product stock
  Future<Product?> updateProductStock(
      String productId, double newQuantity) async {
    try {
      final product = getProductById(productId);
      if (product != null) {
        product.quantityInStock = newQuantity;
        product.updatedAt = DateTime.now();
        await _productBox.put(productId, product);
        return product;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to update stock: $e');
    }
  }

  /// Bulk import products
  Future<void> bulkImportProducts(List<Product> products) async {
    try {
      for (var product in products) {
        // Check if product already exists by barcode
        final existing = getProductByBarcode(product.barcode);
        if (existing == null) {
          await _productBox.put(product.id, product);
        }
      }
    } catch (e) {
      throw Exception('Failed to bulk import products: $e');
    }
  }

  /// Get product count
  int getProductCount() => _productBox.length;

  /// Clear all products (use with caution!)
  Future<void> clearAllProducts() async {
    try {
      await _productBox.clear();
    } catch (e) {
      throw Exception('Failed to clear products: $e');
    }
  }

  // ============ CART OPERATIONS ============

  /// Add item to cart
  Future<void> addToCart(CartItem item) async {
    try {
      await _cartBox.add(item);
    } catch (e) {
      throw Exception('Failed to add to cart: $e');
    }
  }

  /// Get all cart items
  List<CartItem> getCartItems() {
    try {
      return _cartBox.values.toList();
    } catch (e) {
      print('Error getting cart items: $e');
      return [];
    }
  }

  /// Remove item from cart by index
  Future<void> removeFromCart(int index) async {
    try {
      if (index >= 0 && index < _cartBox.length) {
        await _cartBox.deleteAt(index);
      }
    } catch (e) {
      throw Exception('Failed to remove from cart: $e');
    }
  }

  /// Clear cart
  Future<void> clearCart() async {
    try {
      await _cartBox.clear();
    } catch (e) {
      throw Exception('Failed to clear cart: $e');
    }
  }

  /// Get cart total
  int getCartTotal() {
    try {
      int total = 0;
      for (var item in _cartBox.values) {
        total += item.total;
      }
      return total;
    } catch (e) {
      print('Error calculating cart total: $e');
      return 0;
    }
  }

  /// Get cart item count
  int getCartItemCount() => _cartBox.length;

  // ============ TRANSACTION OPERATIONS ============

  /// Save transaction
  Future<void> saveTransaction(Transaction transaction) async {
    try {
      await _transactionBox.put(transaction.id, transaction);
    } catch (e) {
      throw Exception('Failed to save transaction: $e');
    }
  }

  /// Get all transactions
  List<Transaction> getAllTransactions() {
    try {
      final transactions = _transactionBox.values.toList();
      // Sort by timestamp descending (most recent first)
      transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return transactions;
    } catch (e) {
      print('Error getting transactions: $e');
      return [];
    }
  }

  /// Get transactions for date range
  List<Transaction> getTransactionsByDateRange(DateTime start, DateTime end) {
    try {
      return _transactionBox.values
          .where((t) => t.timestamp.isAfter(start) && t.timestamp.isBefore(end))
          .toList();
    } catch (e) {
      print('Error getting transactions by date range: $e');
      return [];
    }
  }

  /// Get total sales
  int getTotalSales() {
    try {
      int total = 0;
      for (var transaction in _transactionBox.values) {
        total += transaction.totalAmount;
      }
      return total;
    } catch (e) {
      print('Error calculating total sales: $e');
      return 0;
    }
  }

  /// Delete transaction
  Future<void> deleteTransaction(String id) async {
    try {
      await _transactionBox.delete(id);
    } catch (e) {
      throw Exception('Failed to delete transaction: $e');
    }
  }

  /// Get transaction count
  int getTransactionCount() => _transactionBox.length;

  // ============ BILL OPERATIONS ============

  Future<void> saveBill(Bill bill) async {
    await _billsBox.put(bill.billId, bill);
    await _sync.pushChanges(type: 'bill', data: bill);
  }

  List<Bill> getAllBills() {
    // Ensure safety if box not open or empty
    if (!_billsBox.isOpen) return [];
    return _billsBox.values.toList()..sort((a, b) => b.datetime.compareTo(a.datetime));
  }

  // ============ PROFILE OPERATIONS (Model) ============

  Future<void> saveProfile(StoreProfile profile) async {
    await _profileBox.put('profile', profile);
    await _sync.pushChanges(type: 'profile', data: profile);
  }

  StoreProfile? getProfile() => _profileBox.get('profile');
}
