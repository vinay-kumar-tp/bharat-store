import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../services/database_service.dart';
import '../../services/product_lookup_service.dart';

class AddProductScreen extends StatefulWidget {
  final String? initialBarcode;
  final Product? initialProduct;

  const AddProductScreen({
    super.key,
    this.initialBarcode,
    this.initialProduct,
  });

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  late TextEditingController _nameController;
  late TextEditingController _brandController;
  late TextEditingController _descriptionController;
  late TextEditingController _unitController;
  late TextEditingController _priceController;
  late TextEditingController _stockController;
  late TextEditingController _taxRateController;
  late TextEditingController _lowStockLimitController;

  final DatabaseService _db = DatabaseService();
  final ProductLookupService _lookupService = ProductLookupService();

  bool _isSaving = false;

  // Unit options with autocomplete
  final List<String> unitOptions = [
    'kg',
    'grams',
    'g',
    'mg',
    'liters',
    'l',
    'ml',
    'pieces',
    'pcs',
    'units',
    'meters',
    'm',
    'cm',
    'mm',
    'boxes',
    'cartons',
    'packs',
    'dozen',
    'bunch'
  ];

  List<String> filteredUnits = [];

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    filteredUnits = unitOptions;
  }

  void _initializeControllers() {
    if (widget.initialProduct != null) {
      final p = widget.initialProduct!;
      _nameController = TextEditingController(text: p.name);
      _brandController = TextEditingController(text: p.brand ?? '');
      _descriptionController = TextEditingController(text: p.description ?? '');
      _unitController = TextEditingController(text: p.unit);
      _priceController = TextEditingController(
          text: (p.defaultPrice / 100).toStringAsFixed(2));
      _stockController =
          TextEditingController(text: p.quantityInStock.toString());
      _taxRateController = TextEditingController(
        text: (p.taxRate ?? 0).toStringAsFixed(2),
      );
      _lowStockLimitController =
          TextEditingController(text: p.lowStockLimit.toString());
    } else {
      _nameController = TextEditingController();
      _brandController = TextEditingController();
      _descriptionController = TextEditingController();
      _unitController = TextEditingController(text: 'pcs');
      _priceController = TextEditingController(text: '0.00');
      _stockController = TextEditingController(text: '0');
      _taxRateController = TextEditingController(text: '0.00');
      _lowStockLimitController = TextEditingController(text: '5.0');
    }

    _unitController.addListener(_filterUnits);
  }

  void _filterUnits() {
    final query = _unitController.text.toLowerCase();
    if (query.isEmpty) {
      setState(() => filteredUnits = unitOptions);
    } else {
      setState(() {
        filteredUnits = unitOptions
            .where((unit) => unit.toLowerCase().startsWith(query))
            .toList();
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _descriptionController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _taxRateController.dispose();
    _lowStockLimitController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    // Validate required fields
    final errors = <String>[];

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
      final lowStockLimit =
          double.tryParse(_lowStockLimitController.text) ?? 5.0;

      // Use initial barcode (from scanner) if validated, else existing product barcode, else generate new
      final barcode = widget.initialProduct?.barcode ??
          widget.initialBarcode ??
          'MAN_${DateTime.now().millisecondsSinceEpoch}';

      final product = Product(
        barcode: barcode,
        name: _nameController.text.trim(),
        brand: _brandController.text.trim().isEmpty
            ? null
            : _brandController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        unit: _unitController.text.trim(),
        defaultPrice: price,
        quantityInStock: stock,
        source: ProductSource.manual,
        taxRate: taxRate,
        lowStockLimit: lowStockLimit,
        images: widget.initialProduct?.images ?? [],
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
            // Image Preview (if available from API)
            if (widget.initialProduct != null &&
                widget.initialProduct!.images.isNotEmpty)
              Container(
                height: 200,
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    widget.initialProduct!.images.first,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                        child: Icon(Icons.broken_image,
                            size: 50, color: Colors.grey)),
                  ),
                ),
              ),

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
            _buildTextField('Description', _descriptionController, maxLines: 3),
            const SizedBox(height: 20),

            const Text(
              'Pricing & Stock',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _buildUnitDropdown(),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField('Price (₹)', _priceController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Unit suggestions dropdown
            if (filteredUnits.isNotEmpty && _unitController.text.isNotEmpty)
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: filteredUnits
                      .take(5)
                      .map((unit) => ListTile(
                            title: Text(unit),
                            onTap: () {
                              _unitController.text = unit;
                              setState(() => filteredUnits = []);
                            },
                          ))
                      .toList(),
                ),
              ),
            if (filteredUnits.isNotEmpty && _unitController.text.isNotEmpty)
              const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _buildTextField('Stock Qty', _stockController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                      'Low Stock Limit', _lowStockLimitController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildTextField('Tax Rate (%)', _taxRateController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true)),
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
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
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

  Widget _buildUnitDropdown() {
    return TextField(
      controller: _unitController,
      decoration: InputDecoration(
        labelText: 'Unit *',
        hintText: 'Type unit (kg, grams, pieces...)',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        suffixIcon: PopupMenuButton<String>(
          itemBuilder: (context) => unitOptions
              .map((unit) => PopupMenuItem(
                    value: unit,
                    child: Text(unit),
                  ))
              .toList(),
          onSelected: (value) {
            _unitController.text = value;
            setState(() => filteredUnits = []);
          },
          child: const Icon(Icons.arrow_drop_down),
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
}
