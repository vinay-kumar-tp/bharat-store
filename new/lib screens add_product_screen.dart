import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/database_service.dart';
import '../services/product_lookup_service.dart';

class AddProductScreen extends StatefulWidget {
  final String? initialBarcode;
  final Product? initialProduct;

  const AddProductScreen({
    Key? key,
    this.initialBarcode,
    this.initialProduct,
  }) : super(key: key);

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  late TextEditingController _barcodeController;
  late TextEditingController _nameController;
  late TextEditingController _brandController;
  late TextEditingController _descriptionController;
  late TextEditingController _unitController;
  late TextEditingController _priceController;
  late TextEditingController _stockController;
  late TextEditingController _taxRateController;

  final DatabaseService _db = DatabaseService();
  final ProductLookupService _lookupService = ProductLookupService();

  bool _isSaving = false;
  bool _isLookingUp = false;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    if (widget.initialProduct != null) {
      final p = widget.initialProduct!;
      _barcodeController = TextEditingController(text: p.barcode);
      _nameController = TextEditingController(text: p.name);
      _brandController = TextEditingController(text: p.brand ?? '');
      _descriptionController = TextEditingController(text: p.description ?? '');
      _unitController = TextEditingController(text: p.unit);
      _priceController =
          TextEditingController(text: (p.defaultPrice / 100).toStringAsFixed(2));
      _stockController = TextEditingController(text: p.quantityInStock.toString());
      _taxRateController = TextEditingController(
        text: (p.taxRate ?? 0).toStringAsFixed(2),
      );
    } else {
      _barcodeController = TextEditingController(text: widget.initialBarcode ?? '');
      _nameController = TextEditingController();
      _brandController = TextEditingController();
      _descriptionController = TextEditingController();
      _unitController = TextEditingController(text: 'pcs');
      _priceController = TextEditingController(text: '0.00');
      _stockController = TextEditingController(text: '0');
      _taxRateController = TextEditingController(text: '0.00');
    }
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _brandController.dispose();
    _descriptionController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _taxRateController.dispose();
    super.dispose();
  }

  Future<void> _lookupBarcode() async {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a barcode')),
      );
      return;
    }

    setState(() => _isLookingUp = true);

    try {
      final product = await _lookupService.lookupProduct(barcode);

      if (mounted) {
        if (product != null) {
          // Pre-fill form with API results
          _nameController.text = product.name;
          _brandController.text = product.brand ?? '';
          _descriptionController.text = product.description ?? '';
          _unitController.text = product.unit;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Found: ${product.name} (via ${_getSourceLabel(product.source)})',
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Product not found in any database - enter manually'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lookup error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLookingUp = false);
    }
  }

  Future<void> _saveProduct() async {
    // Validate required fields
    final errors = <String>[];

    if (_barcodeController.text.trim().isEmpty) {
      errors.add('Barcode is required');
    }
    if (_nameController.text.trim().isEmpty) {
      errors.add('Product name is required');
    }
    if (_unitController.text.trim().isEmpty) {
      errors.add('Unit is required');
    }

    if (errors.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errors.join(', '))),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final price = (double.parse(_priceController.text) * 100).toInt();
      final stock = double.parse(_stockController.text);
      final taxRate = double.tryParse(_taxRateController.text);

      final product = Product(
        barcode: _barcodeController.text.trim(),
        name: _nameController.text.trim(),
        brand: _brandController.text.trim().isEmpty ? null : _brandController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        unit: _unitController.text.trim(),
        defaultPrice: price,
        quantityInStock: stock,
        source: ProductSource.manual,
        taxRate: taxRate,
      );

      await _db.saveProduct(product);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product added successfully')),
        );
        Navigator.pop(context, product);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Product'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Barcode section with lookup
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Barcode',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _barcodeController,
                            readOnly: widget.initialBarcode != null,
                            decoration: InputDecoration(
                              hintText: 'Scan or enter barcode',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _isLookingUp ? null : _lookupBarcode,
                          icon: _isLookingUp
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.search),
                          label: const Text('Lookup'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Product details
            const Text(
              'Product Details',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),

            _buildTextField('Product Name *', _nameController),
            const SizedBox(height: 16),
            _buildTextField('Brand', _brandController),
            const SizedBox(height: 16),
            _buildTextField('Description', _descriptionController,
                maxLines: 3),
            const SizedBox(height: 20),

            const Text(
              'Pricing & Stock',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _buildTextField('Unit *', _unitController,
                      keyboardType: TextInputType.text),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField('Price (₹)', _priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _buildTextField('Stock Qty', _stockController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField('Tax Rate (%)', _taxRateController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                ),
              ],
            ),
            const SizedBox(height: 40),

            // Action buttons
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProduct,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text('Save Product'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  String _getSourceLabel(ProductSource source) {
    switch (source) {
      case ProductSource.openFoodFacts:
        return 'OpenFoodFacts';
      case ProductSource.upcSearch:
        return 'UPC Search';
      case ProductSource.local:
      case ProductSource.manual:
        return 'Manual';
    }
  }
}
