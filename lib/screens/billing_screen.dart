import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/database_service.dart';
import 'barcode_scanner_screen.dart';
import 'receipt_screen.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({Key? key}) : super(key: key);

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final DatabaseService _db = DatabaseService();
  final TextEditingController _searchController = TextEditingController();

  List<CartItem> _cartItems = [];
  List<Product> _allProducts = [];
  List<Product> _filteredProducts = [];
  bool _showSearchSuggestions = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_onSearchChanged);
  }

  void _loadData() {
    setState(() {
      _cartItems = _db.getCartItems();
      _allProducts = _db.getAllProducts();
    });
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = [];
        _showSearchSuggestions = false;
      } else {
        _filteredProducts = _allProducts
            .where((p) =>
                p.name.toLowerCase().startsWith(query) ||
                p.barcode.toLowerCase().contains(query))
            .toList();
        _showSearchSuggestions = _filteredProducts.isNotEmpty;
      }
    });
  }

  void _addProductToCart(Product product) {
    _showAddQuantityDialog(product);
  }

  void _showAddQuantityDialog(Product product) {
    final quantityController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add ${product.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Price: ${product.displayPrice}'),
            const SizedBox(height: 16),
            TextField(
              controller: quantityController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Quantity (${product.unit})',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final qty = double.tryParse(quantityController.text);
              if (qty != null && qty > 0) {
                _addToCart(product, qty);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter valid quantity')),
                );
              }
            },
            child: const Text('Add to Cart'),
          ),
        ],
      ),
    );
  }

  Future<void> _addToCart(Product product, double quantity) async {
    // Check if product already in cart
    int existingIndex = _cartItems.indexWhere((c) => c.productId == product.id);

    if (existingIndex >= 0) {
      // Update existing item
      final existingItem = _cartItems[existingIndex];
      final newQuantity = existingItem.quantity + quantity;
      await _db.removeFromCart(existingIndex);
      final cartItem = CartItem(
        productId: product.id,
        quantity: newQuantity,
        pricePerUnit: product.defaultPrice,
      );
      await _db.addToCart(cartItem);
    } else {
      // Add new item
      final cartItem = CartItem(
        productId: product.id,
        quantity: quantity,
        pricePerUnit: product.defaultPrice,
      );
      await _db.addToCart(cartItem);
    }

    _searchController.clear();
    _loadData();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product.name} added to cart')),
    );
  }

  void _navigateToScanner() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const BarcodeScannerScreen(isCheckout: true),
      ),
    );
    _loadData();
  }

  Future<void> _updateCartQuantity(int index, double newQuantity) async {
    if (newQuantity <= 0) {
      await _db.removeFromCart(index);
    } else {
      final item = _cartItems[index];
      await _db.removeFromCart(index);
      final updatedItem = CartItem(
        productId: item.productId,
        quantity: newQuantity,
        pricePerUnit: item.pricePerUnit,
      );
      await _db.addToCart(updatedItem);
    }
    _loadData();
  }

  Future<void> _removeItem(int index) async {
    await _db.removeFromCart(index);
    _loadData();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Item removed from cart')),
    );
  }

  int _getCartTotal() {
    int total = 0;
    for (var item in _cartItems) {
      total += item.total;
    }
    return total;
  }

  void _proceedToPayment() {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cart is empty')),
      );
      return;
    }

    // Get product details for receipt
    final receipt = _cartItems.map((item) {
      final product = _allProducts.firstWhere((p) => p.id == item.productId);
      return {
        'product': product,
        'quantity': item.quantity,
        'pricePerUnit': item.pricePerUnit,
      };
    }).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReceiptScreen(
          cartItems: receipt.cast<Map<String, dynamic>>(),
          total: _getCartTotal().toDouble(),
          onPaymentSuccess: _onPaymentSuccess,
        ),
      ),
    );
  }

  void _onPaymentSuccess() async {
    // Reduce product quantities in database
    for (var item in _cartItems) {
      final product =
          _allProducts.firstWhere((p) => p.id == item.productId);
      final updatedProduct = product.copyWith(
        quantityInStock: product.quantityInStock - item.quantity,
      );
      await _db.saveProduct(updatedProduct);
    }

    // Clear cart
    await _db.clearCart();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment successful!')),
      );
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Billing'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search products by name...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _navigateToScanner,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan'),
                    ),
                  ],
                ),
                if (_showSearchSuggestions)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _filteredProducts.length,
                      itemBuilder: (context, index) {
                        final product = _filteredProducts[index];
                        return ListTile(
                          title: Text(product.name),
                          subtitle: Text(
                              '${product.displayPrice} | ${product.quantityInStock} ${product.unit} in stock'),
                          onTap: () => _addProductToCart(product),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          // Cart section
          Expanded(
            child: _cartItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Cart is empty',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _cartItems.length,
                    itemBuilder: (context, index) {
                      final item = _cartItems[index];
                      final product = _allProducts
                          .firstWhere((p) => p.id == item.productId);
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${product.displayPrice} × ${item.quantity} ${product.unit}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Total: ${item.displayTotal}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Quantity controls
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 32,
                                    height: 32,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      iconSize: 16,
                                      icon: const Icon(Icons.add),
                                      onPressed: () => _updateCartQuantity(
                                          index, item.quantity + 0.5),
                                    ),
                                  ),
                                  Text(
                                    '${item.quantity}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(
                                    width: 32,
                                    height: 32,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      iconSize: 16,
                                      icon: const Icon(Icons.remove),
                                      onPressed: () => _updateCartQuantity(
                                          index, item.quantity - 0.5),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.delete,
                                    color: Colors.red),
                                onPressed: () => _removeItem(index),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          // Total and checkout
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              border: Border(
                top: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cart Total:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '₹${(_getCartTotal() / 100).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _proceedToPayment,
                    child: const Text('Proceed to Payment'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
