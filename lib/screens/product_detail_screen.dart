import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/product.dart';
import '../services/database_service.dart';
import '../services/product_lookup_service.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  final bool isNew;

  const ProductDetailScreen({
    super.key,
    required this.product,
    this.isNew = false,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Product _product;
  final DatabaseService _db = DatabaseService();
  final ProductLookupService _lookupService = ProductLookupService();

  late TextEditingController _nameController;
  late TextEditingController _brandController;
  late TextEditingController _priceController;
  late TextEditingController _unitController;
  late TextEditingController _stockController;

  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _initializeControllers();
  }

  void _initializeControllers() {
    _nameController = TextEditingController(text: _product.name);
    _brandController = TextEditingController(text: _product.brand ?? '');
    _priceController = TextEditingController(
      text: (_product.defaultPrice / 100).toStringAsFixed(2),
    );
    _unitController = TextEditingController(text: _product.unit);
    _stockController = TextEditingController(
      text: _product.quantityInStock.toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product name is required')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final price = (double.parse(_priceController.text) * 100).toInt();
      final stock = double.parse(_stockController.text);

      _product = _product.copyWith(
        name: _nameController.text.trim(),
        brand: _brandController.text.trim(),
        defaultPrice: price,
        unit: _unitController.text.trim(),
        quantityInStock: stock,
        updatedAt: DateTime.now(),
      );

      await _db.saveProduct(_product);

      if (mounted) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product saved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _refreshFromAPI() async {
    setState(() => _isSaving = true);

    try {
      final updated = await _lookupService.refreshProductInfo(_product);
      if (updated != null && mounted) {
        setState(() {
          _product = updated;
          _initializeControllers();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Product info refreshed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Refresh failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteProduct() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product?'),
        content: Text(
          'Are you sure you want to delete "${_product.name}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm ?? false) {
      try {
        await _db.deleteProduct(_product.id);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Product deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Details'),
        actions: [
          if (!_isEditing && !widget.isNew)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _isSaving ? null : _refreshFromAPI,
              tooltip: 'Refresh from API',
            ),
          if (_isEditing)
            TextButton(
              onPressed: _isSaving
                  ? null
                  : () {
                      _saveProduct();
                    },
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('SAVE'),
            ),
          if (!_isEditing)
            PopupMenuButton(
              itemBuilder: (context) => [
                PopupMenuItem(
                  child: const Text('Edit'),
                  onTap: () => setState(() => _isEditing = true),
                ),
                PopupMenuItem(
                  onTap: _deleteProduct,
                  child: const Text('Delete'),
                ),
              ],
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image
            if (_product.images.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: _product.images.first,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    height: 200,
                    color: Colors.grey[300],
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 200,
                    color: Colors.grey[300],
                    child: const Icon(Icons.image_not_supported),
                  ),
                ),
              )
            else
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(child: Icon(Icons.image_not_supported)),
              ),
            const SizedBox(height: 20),

            // Info card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Source', _getSourceLabel(_product.source)),
                    const SizedBox(height: 12),
                    _buildInfoRow('Barcode', _product.barcode),
                    if (_product.sku != null) ...[
                      const SizedBox(height: 12),
                      _buildInfoRow('SKU', _product.sku!),
                    ],
                    const SizedBox(height: 12),
                    _buildInfoRow('Stock Status', _product.getStockStatus(),
                        isStatus: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Editable fields
            if (_isEditing) ...[
              _buildTextField('Product Name', _nameController),
              const SizedBox(height: 16),
              _buildTextField('Brand', _brandController),
              const SizedBox(height: 16),
              _buildTextField('Unit', _unitController),
              const SizedBox(height: 16),
              _buildTextField('Price (₹)', _priceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true)),
              const SizedBox(height: 16),
              _buildTextField('Stock Quantity', _stockController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true)),
            ] else ...[
              _buildDisplayField('Product Name', _product.name),
              const SizedBox(height: 12),
              _buildDisplayField('Brand', _product.brand ?? 'N/A'),
              const SizedBox(height: 12),
              _buildDisplayField('Unit', _product.unit),
              const SizedBox(height: 12),
              _buildDisplayField('Default Price', _product.displayPrice),
              const SizedBox(height: 12),
              _buildDisplayField('Stock', _product.quantityInStock.toString()),
            ],

            if (_product.description != null &&
                _product.description!.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'Description',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                _product.description!,
                style: const TextStyle(fontSize: 13),
              ),
            ],

            if (_product.ingredients != null &&
                _product.ingredients!.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'Ingredients',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                _product.ingredients!,
                style: const TextStyle(fontSize: 13),
              ),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _buildDisplayField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isStatus = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: Colors.grey)),
        if (isStatus)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color:
                  value == 'In Stock' ? Colors.green[100] : Colors.orange[100],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: value == 'In Stock'
                    ? Colors.green[900]
                    : Colors.orange[900],
              ),
            ),
          )
        else
          Text(value,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      ],
    );
  }

  String _getSourceLabel(ProductSource source) {
    switch (source) {
      case ProductSource.local:
        return 'Local DB';
      case ProductSource.openFoodFacts:
        return 'OpenFoodFacts';
      case ProductSource.upcSearch:
        return 'UPC Search';
      case ProductSource.manual:
        return 'Manual Entry';
    }
  }
}
