import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/database_service.dart';
import 'barcode_scanner_screen.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({Key? key}) : super(key: key);

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final DatabaseService _db = DatabaseService();

  List<CartItem> _cartItems = [];
  List<Product> _products = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _cartItems = _db.getCartItems();
      _products = _db.getAllProducts();
    });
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

  void _removeItem(int index) async {
    await _db.removeFromCart(index);
    _loadData();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Item removed from cart')),
    );
  }

  void _updateQuantity(int index, double newQuantity) async {
    if (newQuantity <= 0) {
      _removeItem(index);
      return;
    }

    final item = _cartItems[index];
    item.quantity = newQuantity;
    await _db.removeFromCart(index);
    await _db.addToCart(item);
    _loadData();
  }

  void _completeTransaction() async {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cart is empty')),
      );
      return;
    }

    // Calculate totals
    int totalAmount = 0;
    int taxAmount = 0;

    for (var item in _cartItems) {
      final product = _getProduct(item.productId);
      if (product != null) {
        int itemTotal = item.total;
        totalAmount += itemTotal;

        if (product.taxRate != null && product.taxRate! > 0) {
          final tax = (itemTotal * product.taxRate!) ~/ 100;
          taxAmount += tax;
        }
      }
    }

    // Create and save transaction
    final transaction = Transaction(
      items: _cartItems,
      totalAmount: totalAmount + taxAmount,
      taxAmount: taxAmount,
    );

    try {
      await _db.saveTransaction(transaction);

      // Optionally update product stock
      for (var item in _cartItems) {
        final product = _getProduct(item.productId);
        if (product != null) {
          await _db.updateProductStock(
            product.id,
            product.quantityInStock - item.quantity,
          );
        }
      }

      // Clear cart
      await _db.clearCart();
      _loadData();

      if (mounted) {
        _showSuccessDialog(transaction);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showSuccessDialog(Transaction transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Transaction Complete'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Items: ${transaction.items.length}'),
            const SizedBox(height: 8),
            Text('Total: ${transaction.displayTotal}'),
            Text('Tax: ${transaction.displayTax}'),
            const SizedBox(height: 16),
            Text(
              'ID: ${transaction.id.substring(0, 8)}...',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Product? _getProduct(String productId) {
    try {
      return _products.firstWhere((p) => p.id == productId);
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartTotal = _db.getCartTotal();
    final cartCount = _db.getCartItemCount();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Billing'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Cart summary
          Container(
            color: Colors.blue[50],
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Items in Cart', style: TextStyle(color: Colors.grey)),
                    Text(
                      cartCount.toString(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Total', style: TextStyle(color: Colors.grey)),
                    Text(
                      '₹${(cartTotal / 100).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Cart items list
          Expanded(
            child: _cartItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Cart is empty',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _cartItems.length,
                    itemBuilder: (context, index) {
                      final item = _cartItems[index];
                      final product = _getProduct(item.productId);

                      if (product == null) return const SizedBox.shrink();

                      return _buildCartItemTile(item, product, index);
                    },
                  ),
          ),

          // Action buttons
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _navigateToScanner,
                    icon: const Icon(Icons.qr_code),
                    label: const Text('Add Item'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _cartItems.isEmpty ? null : _completeTransaction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    child: const Text(
                      'Complete Sale',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemTile(CartItem item, Product product, int index) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.displayPrice,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 100,
              child: Row(
                children: [
                  IconButton(
                    iconSize: 18,
                    padding: EdgeInsets.zero,
                    onPressed: () =>
                        _updateQuantity(index, item.quantity - 1),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Expanded(
                    child: Text(
                      '${item.quantity.toStringAsFixed(1)} ${product.unit}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    iconSize: 18,
                    padding: EdgeInsets.zero,
                    onPressed: () =>
                        _updateQuantity(index, item.quantity + 1),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ),
            SizedBox(width: 80, child: Text(item.displayTotal, textAlign: TextAlign.right)),
            IconButton(
              iconSize: 18,
              padding: EdgeInsets.zero,
              onPressed: () => _removeItem(index),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }
}
