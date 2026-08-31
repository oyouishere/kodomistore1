import 'package:flutter/material.dart';
import '../models/category.dart';
import '../models/supplier.dart';
import '../models/product.dart';
import '../providers/app_store.dart';
import '../utils/image_url_formatter.dart';
import '../widgets/product_image_view.dart';

class ProductFormDialog extends StatefulWidget {
  final AppStore store;
  final Product? productToEdit;

  const ProductFormDialog({
    super.key,
    required this.store,
    this.productToEdit,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _packingController;
  late TextEditingController _sizeController;
  late TextEditingController _buyInController;
  late TextEditingController _wholesaleController;
  late TextEditingController _retailController;
  late TextEditingController _photoController;
  bool _isSaving = false;

  String? _selectedCategoryId;
  String? _selectedSupplierId;

  @override
  void initState() {
    super.initState();
    final p = widget.productToEdit;
    _nameController = TextEditingController(text: p?.name ?? '');
    _packingController = TextEditingController(text: p?.packing ?? '');
    _sizeController = TextEditingController(text: p?.size ?? '');
    _buyInController = TextEditingController(
        text: p != null ? p.buyInPrice.round().toString() : '');
    _wholesaleController = TextEditingController(
        text: p != null ? p.wholesalePrice.round().toString() : '');
    _retailController = TextEditingController(
        text: p != null ? p.retailPrice.round().toString() : '');
    _photoController = TextEditingController(text: p?.photo ?? '');

    _selectedCategoryId = p?.categoryId ??
        (widget.store.categories.isNotEmpty
            ? widget.store.categories.first.id
            : null);
    _selectedSupplierId = p?.supplierId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _packingController.dispose();
    _sizeController.dispose();
    _buyInController.dispose();
    _wholesaleController.dispose();
    _retailController.dispose();
    _photoController.dispose();
    super.dispose();
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a Category')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final rawPhoto = _photoController.text.trim();
    String? finalPhoto;
    if (rawPhoto.isNotEmpty) {
      finalPhoto = await ImageUrlFormatter.resolveWebpageImage(rawPhoto);
    }

    final isEdit = widget.productToEdit != null;
    final newProduct = Product(
      id: widget.productToEdit?.id ??
          'prod_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      categoryId: _selectedCategoryId!,
      packing: _packingController.text.trim().isEmpty
          ? null
          : _packingController.text.trim(),
      size:
          _sizeController.text.trim().isEmpty ? null : _sizeController.text.trim(),
      supplierId: _selectedSupplierId,
      buyInPrice: double.tryParse(_buyInController.text.trim()) ?? 0,
      wholesalePrice: double.tryParse(_wholesaleController.text.trim()) ?? 0,
      retailPrice: double.tryParse(_retailController.text.trim()) ?? 0,
      lastInvoiceDate: widget.productToEdit?.lastInvoiceDate,
      priceTrend: widget.productToEdit?.priceTrend ?? PriceTrend.none,
      photo: finalPhoto,
    );

    if (isEdit) {
      widget.store.updateProduct(newProduct);
    } else {
      widget.store.addProduct(newProduct);
    }

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.store.categories;
    final suppliers = widget.store.suppliers;

    return AlertDialog(
      title: Text(
        widget.productToEdit != null ? 'Edit Product' : 'Add New Product',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Product Name *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Product name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _photoController,
                        onChanged: (val) {
                          setState(() {});
                        },
                        decoration: const InputDecoration(
                          labelText: 'Photo / Webpage Link (Optional)',
                          hintText: 'Paste direct image or product page link',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.image_outlined),
                        ),
                      ),
                    ),
                    if (_photoController.text.trim().isNotEmpty) ...[
                      const SizedBox(width: 8),
                      ProductImageView(
                        photoUrl: _photoController.text.trim(),
                        width: 52,
                        height: 52,
                        fallbackIconSize: 24,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedCategoryId,
                  decoration: const InputDecoration(
                    labelText: 'Category * (Mandatory)',
                    border: OutlineInputBorder(),
                  ),
                  items: categories.map((cat) {
                    return DropdownMenuItem<String>(
                      value: cat.id,
                      child: Text(cat.name),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedCategoryId = val;
                    });
                  },
                  validator: (v) => v == null ? 'Category is required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _packingController,
                        decoration: const InputDecoration(
                          labelText: 'Packing (e.g. Box, Bottle)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _sizeController,
                        decoration: const InputDecoration(
                          labelText: 'Size (e.g. 500g, 1L)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: _selectedSupplierId,
                  decoration: const InputDecoration(
                    labelText: 'Default Supplier (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None / Any Supplier'),
                    ),
                    ...suppliers.map((sup) {
                      return DropdownMenuItem<String?>(
                        value: sup.id,
                        child: Text(sup.name),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedSupplierId = val;
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _buyInController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Buy In Price (៛ KHR)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _wholesaleController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Wholesale (៛)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _retailController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Retail (៛)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save Product'),
        ),
      ],
    );
  }
}
