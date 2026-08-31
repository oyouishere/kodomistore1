import 'package:flutter/material.dart';
import '../models/planning.dart';
import '../models/product.dart';
import '../providers/app_store.dart';
import '../utils/currency_formatter.dart';

class PlanningDetailScreen extends StatefulWidget {
  final AppStore store;
  final PlanningHeader? planningToEdit;

  const PlanningDetailScreen({
    super.key,
    required this.store,
    this.planningToEdit,
  });

  @override
  State<PlanningDetailScreen> createState() => _PlanningDetailScreenState();
}

class _PlanningDetailScreenState extends State<PlanningDetailScreen> {
  late TextEditingController _titleController;
  late List<PlanningItem> _items;
  late PlanningStatus _status;

  @override
  void initState() {
    super.initState();
    final p = widget.planningToEdit;
    final defaultTitle =
        'Planning – ${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}';

    _titleController = TextEditingController(text: p?.title ?? defaultTitle);
    _items = p != null ? List.from(p.items) : [];
    _status = p?.status ?? PlanningStatus.draft;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  double get _totalAmount =>
      _items.fold(0.0, (sum, item) => sum + item.totalPurchasePrice);

  void _save(PlanningStatus newStatus) {
    final isEdit = widget.planningToEdit != null;
    final header = PlanningHeader(
      id: widget.planningToEdit?.id ??
          'plan_${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text.trim().isEmpty
          ? 'Planning – ${DateTime.now().toString().split(' ')[0]}'
          : _titleController.text.trim(),
      dateCreated: widget.planningToEdit?.dateCreated ?? DateTime.now(),
      status: newStatus,
      items: _items,
    );

    if (isEdit) {
      widget.store.updatePlanning(header);
    } else {
      widget.store.addPlanning(header);
    }

    Navigator.of(context).pop();
  }

  void _showAddItemDialog({PlanningItem? itemToEdit, int? indexToEdit}) {
    showDialog(
      context: context,
      builder: (ctx) => _PlanningItemDialog(
        store: widget.store,
        itemToEdit: itemToEdit,
        onSave: (newItem) {
          setState(() {
            if (indexToEdit != null) {
              _items[indexToEdit] = newItem;
            } else {
              final newNo = _items.length + 1;
              _items.add(newItem.copyWith(no: newNo));
            }
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.planningToEdit == null
            ? 'New Purchase Planning'
            : 'Planning Session Details'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Header Form Card
          Card(
            margin: const EdgeInsets.all(12),
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Planning Title',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Status: ${_status.label}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _showAddItemDialog(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Item'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Planning Items List / Table
          Expanded(
            child: _items.isEmpty
                ? const Center(
                    child: Text(
                      'No items added yet. Tap "+ Add Item" to populate this planning list.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final category = widget.store.getCategoryById(item.categoryId);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            '${item.no}. ${item.name}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${category?.name ?? "No Category"} • ${item.packing ?? ""} ${item.size ?? ""}'
                                    .trim(),
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Qty: ${item.qtyOrder} | Buy In: ${CurrencyFormatter.formatKHR(item.buyInPrice)} | Retail: ${CurrencyFormatter.formatKHR(item.retailPrice)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.formatKHR(item.totalPurchasePrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.teal,
                                  fontSize: 14,
                                ),
                              ),
                              if (item.status == PlanningItemStatus.invoiced)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'Invoiced',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.green.shade900,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          onTap: () => _showAddItemDialog(
                            itemToEdit: item,
                            indexToEdit: index,
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Footer Total & Actions
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Planning Total Amount:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatKHR(_totalAmount),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _save(PlanningStatus.draft),
                          child: const Text('Save Draft'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _save(PlanningStatus.ready),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Mark Ready'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanningItemDialog extends StatefulWidget {
  final AppStore store;
  final PlanningItem? itemToEdit;
  final Function(PlanningItem) onSave;

  const _PlanningItemDialog({
    required this.store,
    this.itemToEdit,
    required this.onSave,
  });

  @override
  State<_PlanningItemDialog> createState() => _PlanningItemDialogState();
}

class _PlanningItemDialogState extends State<_PlanningItemDialog> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedProductId;
  late TextEditingController _nameController;
  late TextEditingController _packingController;
  late TextEditingController _sizeController;
  late TextEditingController _qtyController;
  late TextEditingController _buyInController;
  late TextEditingController _wholesaleController;
  late TextEditingController _retailController;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    final item = widget.itemToEdit;
    _selectedProductId = item?.productId;
    _nameController = TextEditingController(text: item?.name ?? '');
    _packingController = TextEditingController(text: item?.packing ?? '');
    _sizeController = TextEditingController(text: item?.size ?? '');
    _qtyController = TextEditingController(
        text: item != null ? item.qtyOrder.toString() : '1');
    _buyInController = TextEditingController(
        text: item != null ? item.buyInPrice.round().toString() : '');
    _wholesaleController = TextEditingController(
        text: item != null ? item.wholesalePrice.round().toString() : '');
    _retailController = TextEditingController(
        text: item != null ? item.retailPrice.round().toString() : '');
    _selectedCategoryId = item?.categoryId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _packingController.dispose();
    _sizeController.dispose();
    _qtyController.dispose();
    _buyInController.dispose();
    _wholesaleController.dispose();
    _retailController.dispose();
    super.dispose();
  }

  void _onProductSelected(String? productId) {
    setState(() {
      _selectedProductId = productId;
      if (productId != null) {
        final product = widget.store.getProductById(productId);
        if (product != null) {
          _nameController.text = product.name;
          _packingController.text = product.packing ?? '';
          _sizeController.text = product.size ?? '';
          _selectedCategoryId = product.categoryId;

          // Auto-fill prices from product's most recent invoice or master product
          final autoPrices = widget.store.getProductAutoFillPrices(product);
          _buyInController.text = autoPrices['buyInPrice']!.round().toString();
          _wholesaleController.text =
              autoPrices['wholesalePrice']!.round().toString();
          _retailController.text = autoPrices['retailPrice']!.round().toString();
        }
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final item = PlanningItem(
      id: widget.itemToEdit?.id ??
          'pi_${DateTime.now().millisecondsSinceEpoch}',
      no: widget.itemToEdit?.no ?? 1,
      productId: _selectedProductId,
      name: _nameController.text.trim(),
      categoryId: _selectedCategoryId,
      packing: _packingController.text.trim().isEmpty
          ? null
          : _packingController.text.trim(),
      size:
          _sizeController.text.trim().isEmpty ? null : _sizeController.text.trim(),
      qtyOrder: double.tryParse(_qtyController.text.trim()) ?? 1,
      buyInPrice: double.tryParse(_buyInController.text.trim()) ?? 0,
      wholesalePrice: double.tryParse(_wholesaleController.text.trim()) ?? 0,
      retailPrice: double.tryParse(_retailController.text.trim()) ?? 0,
      status: widget.itemToEdit?.status ?? PlanningItemStatus.pending,
    );

    widget.onSave(item);
    Navigator.of(context).pop();
  }

  void _showSearchProductModal() {
    final products = widget.store.products;
    String searchQuery = '';

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredProducts = products.where((p) {
              if (searchQuery.trim().isEmpty) return true;
              return p.name
                  .toLowerCase()
                  .contains(searchQuery.toLowerCase().trim());
            }).toList();

            return AlertDialog(
              title: const Text('Search & Select Product'),
              content: SizedBox(
                width: 400,
                height: 400,
                child: Column(
                  children: [
                    TextField(
                      autofocus: true,
                      onChanged: (val) {
                        setModalState(() {
                          searchQuery = val;
                        });
                      },
                      decoration: const InputDecoration(
                        hintText: 'Search product by name...',
                        prefixIcon: Icon(Icons.search, color: Colors.teal),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        children: [
                          ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Colors.grey,
                              child: Icon(Icons.edit,
                                  color: Colors.white, size: 18),
                            ),
                            title: const Text(
                              'Custom Entry (Free Text)',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: const Text(
                                'Enter product name & details manually'),
                            selected: _selectedProductId == null,
                            onTap: () {
                              _onProductSelected(null);
                              Navigator.of(ctx).pop();
                            },
                          ),
                          const Divider(),
                          ...filteredProducts.map((p) {
                            final category =
                                widget.store.getCategoryById(p.categoryId);
                            final isSelected = p.id == _selectedProductId;

                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isSelected
                                    ? Colors.teal
                                    : Colors.teal.shade50,
                                child: Icon(
                                  Icons.shopping_bag_outlined,
                                  color:
                                      isSelected ? Colors.white : Colors.teal,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                p.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '${category?.name ?? "Category"} • ${p.packing ?? ""} ${p.size ?? ""}'
                                    .trim(),
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Text(
                                CurrencyFormatter.formatKHR(p.buyInPrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.teal,
                                ),
                              ),
                              selected: isSelected,
                              onTap: () {
                                _onProductSelected(p.id);
                                Navigator.of(ctx).pop();
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedProduct = widget.store.getProductById(_selectedProductId);
    final categories = widget.store.categories;

    return AlertDialog(
      title: Text(widget.itemToEdit != null ? 'Edit Item' : 'Add Item'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 380,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: _showSearchProductModal,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Select Existing Product (Searchable)',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.search, color: Colors.teal),
                    ),
                    child: Text(
                      selectedProduct != null
                          ? selectedProduct.name
                          : 'Custom Entry (Free Text)',
                      style: TextStyle(
                        fontWeight: selectedProduct != null
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: selectedProduct != null
                            ? Colors.black87
                            : Colors.grey.shade700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Item Name *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: _selectedCategoryId,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: categories.map((cat) {
                    return DropdownMenuItem(
                      value: cat.id,
                      child: Text(cat.name),
                    );
                  }).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedCategoryId = val;
                    });
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _packingController,
                        decoration: const InputDecoration(
                          labelText: 'Packing',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _sizeController,
                        decoration: const InputDecoration(
                          labelText: 'Size',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qty Order *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _buyInController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Buy In Price (៛)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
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
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
          ),
          child: const Text('Add to Planning'),
        ),
      ],
    );
  }
}
