import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/product.dart';
import '../../services/database_service.dart';
import 'barcode_scanner_screen.dart';
import 'receipt_screen.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final DatabaseService _db = DatabaseService();
  final TextEditingController _searchController = TextEditingController();

  List<CartItem> _cartItems = [];
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  void _loadCart() {
    setState(() {
      _cartItems = _db.getCartItems();
    });
  }

  // Helper to filter products
  List<Product> _getFilteredProducts(List<Product> allProducts) {
    final query = _searchController.text.toLowerCase();
    return allProducts.where((p) {
      final matchesSearch =
          p.name.toLowerCase().contains(query) || p.barcode.contains(query);
      final matchesCategory = _selectedCategory == 'All' ||
          (p.brand ?? 'Uncategorized') == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<double?> _showQuantityDialog(Product product) async {
    final controller = TextEditingController(text: '1');
    return showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Qty for ${product.name}'),
            const SizedBox(height: 4),
            Text(
              'ID: ${product.barcode}',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Quantity (${product.unit})',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final qty = double.tryParse(controller.text) ?? 1;
              Navigator.pop(context, qty);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _addToCart(Product product) async {
    // Always ask for quantity when adding from grid (for both loose and packaged items)
    final qtyToAdd = await _showQuantityDialog(product);
    if (qtyToAdd == null || qtyToAdd <= 0) return;

    // Check if product already in cart
    int existingIndex = _cartItems.indexWhere((c) => c.productId == product.id);

    if (existingIndex >= 0) {
      final existingItem = _cartItems[existingIndex];
      final newQuantity = existingItem.quantity + qtyToAdd;

      // Stock check
      if (newQuantity > product.quantityInStock) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text('Limit reached! Available: ${product.quantityInStock}')));
        return;
      }

      await _db.removeFromCart(existingIndex);
      final updatedItem = CartItem(
        productId: product.id,
        quantity: newQuantity,
        pricePerUnit: product.defaultPrice,
        productName: product.name,
      );
      await _db.addToCart(updatedItem);
    } else {
      if (product.quantityInStock < qtyToAdd) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Not enough stock')));
        return;
      }

      final cartItem = CartItem(
        productId: product.id,
        quantity: qtyToAdd,
        pricePerUnit: product.defaultPrice,
        productName: product.name,
      );
      await _db.addToCart(cartItem);
    }
    _loadCart();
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
          productName: item.productName);
      await _db.addToCart(updatedItem);
    }
    _loadCart();
  }

  int _getCartTotal() => _cartItems.fold(0, (sum, item) => sum + item.total);

  void _onPaymentSuccess(String paymentMethod, String? transactionId) async {
    try {
      List<CartItem> transactionItems = _cartItems.map((item) {
        return CartItem(
          productId: item.productId,
          quantity: item.quantity,
          pricePerUnit: item.pricePerUnit,
          productName: item.productName,
          addedAt: item.addedAt,
        );
      }).toList();

      final transaction = Transaction(
        items: transactionItems,
        totalAmount: _getCartTotal(),
        taxAmount: 0,
        timestamp: DateTime.now(),
        paymentMethod: paymentMethod,
        externalTransactionId: transactionId,
      );

      await _db.saveTransaction(transaction);

      for (var item in _cartItems) {
        final product = _db.getProductById(item.productId); // Get fresh product
        if (product != null) {
          final updatedProduct = product.copyWith(
            quantityInStock: product.quantityInStock - item.quantity,
          );
          await _db.saveProduct(updatedProduct);
        }
      }

      await _db.clearCart();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Sale Completed!')));
        _loadCart();
      }
    } catch (e) {
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: ValueListenableBuilder<Box<Product>>(
          valueListenable: _db.productBox.listenable(),
          builder: (context, box, _) {
            final allProducts = box.values.toList();
            final categories = {
              'All',
              ...allProducts.map((p) => p.brand ?? 'Uncategorized')
            }.toList();
            final filteredProducts = _getFilteredProducts(allProducts);

            return Column(
              children: [
                // 1. Top Bar (Search + Scan)
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(
                                () {}), // Trigger rebuild on text change
                            decoration: InputDecoration(
                              hintText: 'Search items...',
                              prefixIcon: const Icon(Icons.search),
                              filled: true,
                              fillColor: theme.cardTheme.color,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const BarcodeScannerScreen(
                                        isCheckout: true),
                              ),
                            );
                            _loadCart();
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.qr_code_scanner,
                                color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. Category Filter (Horizontal)
                SizedBox(
                  height: 48,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (c, i) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final isSelected = _selectedCategory == cat;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedCategory = cat;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 8),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.cardTheme.color,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : Colors.grey.withOpacity(0.3),
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                        color: theme.colorScheme.primary
                                            .withOpacity(0.3),
                                        blurRadius: 6,
                                        offset: const Offset(0, 3))
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              cat,
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // 3. Product Grid
                Expanded(
                  child: filteredProducts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inventory_2_outlined,
                                  size: 64,
                                  color: Colors.grey.withOpacity(0.5)),
                              const SizedBox(height: 16),
                              Text('No items found',
                                  style: TextStyle(color: Colors.grey[600])),
                            ],
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(
                              16, 0, 16, 80), // Bottom padding for cart panel
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2, // 2 columns
                            childAspectRatio: 0.78,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: filteredProducts.length,
                          itemBuilder: (context, index) {
                            final product = filteredProducts[index];
                            // Simply checking if in cart to show badge
                            final cartQty = _cartItems
                                .firstWhere((c) => c.productId == product.id,
                                    orElse: () => CartItem(
                                        productId: '',
                                        quantity: 0,
                                        pricePerUnit: 0))
                                .quantity;

                            return GestureDetector(
                              onTap: () => _addToCart(product),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  color: theme.cardTheme.color,
                                  borderRadius: BorderRadius.circular(16),
                                  border: cartQty > 0
                                      ? Border.all(
                                          color: theme.colorScheme.primary,
                                          width: 2)
                                      : null,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Image Placeholder
                                    Expanded(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.grey[100],
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                  top: Radius.circular(16)),
                                        ),
                                        child: Center(
                                          child: product.source ==
                                                      ProductSource.local &&
                                                  product.images
                                                      .isNotEmpty // Mock image logic
                                              ? const Icon(Icons.image,
                                                  size: 40) // Placeholder
                                              : Text(
                                                  product.name.characters
                                                      .take(2)
                                                      .toString()
                                                      .toUpperCase(),
                                                  style: TextStyle(
                                                      fontSize: 24,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Colors.grey[400]),
                                                ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            product.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${product.quantityInStock} ${product.unit}',
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[600]),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                product.displayPrice,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      theme.colorScheme.primary,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(4),
                                                decoration: BoxDecoration(
                                                  color:
                                                      theme.colorScheme.primary,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(Icons.add,
                                                    color: Colors.white,
                                                    size: 16),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          }),

      // 4. Floating Cart Bottom Panel
      bottomSheet: _cartItems.isEmpty
          ? null
          : Container(
              color: theme.colorScheme.surface,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${_cartItems.length} Items',
                        style: TextStyle(
                            color: theme.colorScheme.surface,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total'),
                        Text(
                          '₹${(_getCartTotal() / 100).toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () {
                        _showCartDetails(context);
                      },
                      child: const Row(
                        children: [
                          Text('View Cart'),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  void _showCartDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Current Order',
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () async {
                        await _db.clearCart();
                        Navigator.pop(context);
                        _loadCart();
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.all(24),
                  itemCount: _cartItems.length,
                  separatorBuilder: (c, i) => const Divider(),
                  itemBuilder: (context, index) {
                    final item = _cartItems[index];
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.productName ?? 'Unknown',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              Text(
                                  '₹${(item.pricePerUnit / 100).toStringAsFixed(2)} x ${item.quantity}',
                                  style: const TextStyle(color: Colors.grey)),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () =>
                                  _updateCartQuantity(index, item.quantity - 1),
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            Text('${item.quantity.toInt()}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () =>
                                  _updateCartQuantity(index, item.quantity + 1),
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        Text(item.displayTotal,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    );
                  },
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context); // Close sheet
                      // Proceed to payment (using existing ReceiptScreen logic mostly)
                      final receipt = _cartItems.map((item) {
                        return {
                          'product': Product(
                              id: item.productId,
                              barcode: '',
                              name: item.productName ?? '',
                              unit: '',
                              defaultPrice: item.pricePerUnit,
                              quantityInStock: 0,
                              source: ProductSource
                                  .manual), // Mock product wrapper for ReceiptScreen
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
                    },
                    child: Text(
                        'Checkout ₹${(_getCartTotal() / 100).toStringAsFixed(2)}'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
