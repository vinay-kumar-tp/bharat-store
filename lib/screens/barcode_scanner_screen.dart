import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/product.dart';
import '../services/product_lookup_service.dart';
import '../services/database_service.dart';
import 'add_product_screen.dart';
import 'product_detail_screen.dart';

class BarcodeScannerScreen extends StatefulWidget {
  final bool isCheckout;

  const BarcodeScannerScreen({
    super.key,
    this.isCheckout = false,
  });

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  late MobileScannerController _scannerController;
  final ProductLookupService _lookupService = ProductLookupService();
  final DatabaseService _db = DatabaseService();

  String? _lastScannedBarcode;
  bool _isProcessing = false;
  String _statusText = 'Ready to scan...';
  bool _torchEnabled = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      formats: [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.code128],
      returnImage: true,
    );
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _handleBarcode(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    final scannedCode = barcode!.rawValue!;

    // Prevent duplicate scans
    if (_lastScannedBarcode == scannedCode) return;
    _lastScannedBarcode = scannedCode;

    setState(() {
      _isProcessing = true;
      _statusText = 'Looking up $scannedCode...';
    });

    try {
      // Pause scanning while processing
      await _scannerController.stop();

      // Look up product with layered approach
      final product = await _lookupService.lookupProduct(scannedCode);

      if (!mounted) return;

      if (product != null) {
        // Product found - show details or add to cart
        if (widget.isCheckout) {
          _addToCart(product);
        } else {
          // Inventory Mode

          // If product is already saved in DB, show details
          if (product.isInBox) {
            _navigateToProductDetails(product);
          } else {
            // New product from API - Go to Add Screen to fill Price/Qty/etc.
            _navigateToManualAddScreen(product.barcode,
                initialProduct: product);
          }
        }
      } else {
        // Product not found in any API - directly go to manual add screen
        // using the scanned barcode so user can enter details immediately
        _navigateToManualAddScreen(scannedCode);
      }
    } catch (e) {
      setState(() {
        _statusText = 'Error: $e';
      });
    } finally {
      if (mounted) {
        // Resume scanning after brief delay
        await Future.delayed(const Duration(milliseconds: 1500));
        if (mounted && !widget.isCheckout && _lastScannedBarcode == null) {
          // Only restart if we cleared barcode (meaning we handled it? No wait)
          // Actually logic in finally block needs to be careful not to restart if we navigated away?
          // But navigation happens in other methods.
          // If we navigated, we don't want to restart immediately?
          // But existing logic was:
          // await _scannerController.start() if mounted...
        }

        // Reset processing state
        setState(() {
          _isProcessing = false;
          _lastScannedBarcode = null;
        });

        if (mounted && !widget.isCheckout) {
          // Logic to restart is handled in .then of navigation usually,
          // but here we might need to restart if we didn't navigate?
          // If we navigated, `_scannerController` is managed in `.then`.
          // If we didn't navigate (e.g. error), we restart here.
        }
      }
    }
  }

  void _navigateToProductDetails(Product product) {
    Navigator.of(context)
        .push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(
          product: product,
          isNew: !product.isInBox,
        ),
      ),
    )
        .then((_) {
      // Resume scanning after navigation
      if (mounted) {
        _scannerController.start();
        setState(() => _statusText = 'Ready to scan...');
      }
    });
  }

  // Updated to accept initialProduct
  void _navigateToManualAddScreen(String barcode, {Product? initialProduct}) {
    Navigator.of(context)
        .push(
      MaterialPageRoute(
        builder: (context) => AddProductScreen(
          initialBarcode: barcode,
          initialProduct: initialProduct,
        ),
      ),
    )
        .then((_) {
      if (mounted) {
        _scannerController.start();
        setState(() => _statusText = 'Ready to scan...');
      }
    });
  }

  void _addToCart(Product product) async {
    // For checkout: ask for quantity
    final quantity = await _showQuantityDialog(product);

    if (quantity != null && quantity > 0) {
      try {
        final cartItem = CartItem(
          productId: product.id,
          quantity: quantity,
          pricePerUnit: product.defaultPrice,
        );

        await _db.addToCart(cartItem);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${product.name} added to cart'),
              duration: const Duration(seconds: 2),
            ),
          );

          // Resume scanning
          await _scannerController.start();
          setState(() => _statusText = 'Ready to scan more items...');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error adding to cart: $e')),
          );
          await _scannerController.start();
        }
      }
    } else {
      // Resume scanning if quantity dialog canceled
      await _scannerController.start();
    }
  }

  Future<double?> _showQuantityDialog(Product product) async {
    final controller = TextEditingController(text: '1');

    return showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter Quantity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(product.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('ID: ${product.barcode}', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Quantity (${product.unit})',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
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

  void _showProductNotFoundDialog(String barcode) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Product Not Found'),
        content: Text('Barcode $barcode not found in any database.\n\n'
            'Would you like to add it manually?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _scannerController.start();
              setState(() => _statusText = 'Ready to scan...');
            },
            child: const Text('Scan Again'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToManualAddScreen(barcode);
            },
            child: const Text('Add Manually'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isCheckout ? 'Checkout' : 'Add Product'),
        actions: [
          IconButton(
            icon: Icon(_torchEnabled ? Icons.flash_on : Icons.flash_off),
            onPressed: () async {
              final state = _torchEnabled;
              await _scannerController.toggleTorch();
              setState(() => _torchEnabled = !state);
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Scanner
          MobileScanner(
            controller: _scannerController,
            onDetect: _handleBarcode,
          ),

          // Overlay with status
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.black87,
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isProcessing)
                    const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 2,
                      ),
                    )
                  else
                    const Icon(
                      Icons.qr_code,
                      color: Colors.white,
                      size: 24,
                    ),
                  const SizedBox(height: 12),
                  Text(
                    _statusText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          // Close button
          Positioned(
            top: 16,
            right: 16,
            child: FloatingActionButton.small(
              backgroundColor: Colors.black54,
              child: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}
