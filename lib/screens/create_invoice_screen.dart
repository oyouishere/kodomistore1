import 'package:flutter/material.dart';
import '../models/invoice.dart';
import '../models/planning.dart';
import '../models/product.dart';
import '../providers/app_store.dart';
import '../utils/currency_formatter.dart';

class CreateInvoiceScreen extends StatefulWidget {
  final AppStore store;

  const CreateInvoiceScreen({
    super.key,
    required this.store,
  });

  @override
  State<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends State<CreateInvoiceScreen> {
  late TextEditingController _invoiceNoController;
  DateTime _invoiceDate = DateTime.now();
  String? _selectedSupplierId;
  InvoiceSource _source = InvoiceSource.manual;
  final List<InvoiceItem> _draftItems = [];

  @override
  void initState() {
    super.initState();
    _invoiceNoController = TextEditingController(
      text: 'INV-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
    );
  }

  @override
  void dispose() {
    _invoiceNoController.dispose();
    super.dispose();
  }

  double get _totalAmount =>
      _draftItems.fold(0.0, (sum, item) => sum + item.subtotal);

  void _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _invoiceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _invoiceDate = picked;
      });
    }
  }

  void _showSelectFromPlanningDialog() {
    final activePlannings = widget.store.activePlannings;

    if (activePlannings.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active planning lists available.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => _PlanningSelectionDialog(
        activePlannings: activePlannings,
        onConfirm: (selectedIds) {
          _pullSelectedPlanningItems(selectedIds);
        },
      ),
    );
  }

  void _pullSelectedPlanningItems(Set<String> planningItemIds) {
    if (planningItemIds.isEmpty) return;

    for (final planning in widget.store.plannings) {
      for (final pItem in planning.items) {
        if (planningItemIds.contains(pItem.id)) {
          final no = _draftItems.length + 1;
          _draftItems.add(
            InvoiceItem(
              id: 'ii_${DateTime.now().millisecondsSinceEpoch}_$no',
              no: no,
              productId: pItem.productId,
              planningItemId: pItem.id,
              name: pItem.name,
              categoryId: pItem.categoryId,
              packing: pItem.packing,
              size: pItem.size,
              qty: pItem.qtyOrder,
              buyInPrice: pItem.buyInPrice,
              wholesalePrice: pItem.wholesalePrice,
              retailPrice: pItem.retailPrice,
            ),
          );
        }
      }
    }

    setState(() {
      _source = _draftItems.any((it) => it.planningItemId == null)
          ? InvoiceSource.mixed
          : InvoiceSource.fromPlanning;
    });
  }

  void _showAddInvoiceItemDialog({InvoiceItem? itemToEdit, int? indexToEdit}) {
    showDialog(
      context: context,
      builder: (ctx) => _InvoiceItemDialog(
        store: widget.store,
        itemToEdit: itemToEdit,
        onSave: (newItem) {
          setState(() {
            if (indexToEdit != null) {
              _draftItems[indexToEdit] = newItem;
            } else {
              final newNo = _draftItems.length + 1;
              _draftItems.add(newItem.copyWith(no: newNo));
            }
          });
        },
      ),
    );
  }

  void _saveInvoice() {
    if (_draftItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one item to save invoice.')),
      );
      return;
    }

    final draft = InvoiceHeader(
      id: 'inv_${DateTime.now().millisecondsSinceEpoch}',
      invoiceNo: _invoiceNoController.text.trim().isEmpty
          ? 'INV-${DateTime.now().millisecondsSinceEpoch}'
          : _invoiceNoController.text.trim(),
      invoiceDate: _invoiceDate,
      supplierId: _selectedSupplierId,
      source: _source,
      items: _draftItems,
    );

    widget.store.saveInvoice(draft);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Invoice saved successfully! Product prices updated.'),
        backgroundColor: Colors.teal,
      ),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final suppliers = widget.store.suppliers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Purchase Invoice'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Top Header Settings Card
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _invoiceNoController,
                          decoration: const InputDecoration(
                            labelText: 'Invoice No.',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _pickDate,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                '${_invoiceDate.year}-${_invoiceDate.month.toString().padLeft(2, '0')}-${_invoiceDate.day.toString().padLeft(2, '0')}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    value: _selectedSupplierId,
                    decoration: const InputDecoration(
                      labelText: 'Supplier (Optional)',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Select Supplier'),
                      ),
                      ...suppliers.map((sup) => DropdownMenuItem<String?>(
                            value: sup.id,
                            child: Text(sup.name),
                          )),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _selectedSupplierId = val;
                      });
                    },
                  ),
                  const SizedBox(height: 12),

                  // Option buttons: Manual vs From Planning
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _showSelectFromPlanningDialog,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal.shade100,
                            foregroundColor: Colors.teal.shade900,
                          ),
                          icon: const Icon(Icons.playlist_add_check),
                          label: const Text('Select from Planning'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showAddInvoiceItemDialog(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.add),
                          label: const Text('+ Manual Item'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Items Table / List
          Expanded(
            child: _draftItems.isEmpty
                ? const Center(
                    child: Text(
                      'No invoice items added. Click "Select from Planning" or "+ Manual Item".',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _draftItems.length,
                    itemBuilder: (context, index) {
                      final item = _draftItems[index];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            '${item.no}. ${item.name}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Qty: ${item.qty} x ${CurrencyFormatter.formatKHR(item.buyInPrice)} | Retail: ${CurrencyFormatter.formatKHR(item.retailPrice)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                CurrencyFormatter.formatKHR(item.subtotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.teal,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red),
                                onPressed: () {
                                  setState(() {
                                    _draftItems.removeAt(index);
                                  });
                                },
                              ),
                            ],
                          ),
                          onTap: () => _showAddInvoiceItemDialog(
                            itemToEdit: item,
                            indexToEdit: index,
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Footer Total & Save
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
                        'Invoice Total:',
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
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saveInvoice,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Save Invoice & Update Product Prices',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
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

class _InvoiceItemDialog extends StatefulWidget {
  final AppStore store;
  final InvoiceItem? itemToEdit;
  final Function(InvoiceItem) onSave;

  const _InvoiceItemDialog({
    required this.store,
    this.itemToEdit,
    required this.onSave,
  });

  @override
  State<_InvoiceItemDialog> createState() => _InvoiceItemDialogState();
}

class _InvoiceItemDialogState extends State<_InvoiceItemDialog> {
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
    _qtyController =
        TextEditingController(text: item != null ? item.qty.toString() : '1');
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

    final item = InvoiceItem(
      id: widget.itemToEdit?.id ??
          'ii_${DateTime.now().millisecondsSinceEpoch}',
      no: widget.itemToEdit?.no ?? 1,
      productId: _selectedProductId,
      planningItemId: widget.itemToEdit?.planningItemId,
      name: _nameController.text.trim(),
      categoryId: _selectedCategoryId,
      packing: _packingController.text.trim().isEmpty
          ? null
          : _packingController.text.trim(),
      size:
          _sizeController.text.trim().isEmpty ? null : _sizeController.text.trim(),
      qty: double.tryParse(_qtyController.text.trim()) ?? 1,
      buyInPrice: double.tryParse(_buyInController.text.trim()) ?? 0,
      wholesalePrice: double.tryParse(_wholesaleController.text.trim()) ?? 0,
      retailPrice: double.tryParse(_retailController.text.trim()) ?? 0,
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
                              'Manual / Custom Item',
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
      title: Text(widget.itemToEdit != null ? 'Edit Invoice Line' : 'Add Line Item'),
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
                      labelText: 'Select Product (Searchable)',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.search, color: Colors.teal),
                    ),
                    child: Text(
                      selectedProduct != null
                          ? selectedProduct.name
                          : 'Manual / Custom Item',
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
                    return DropdownMenuItem<String?>(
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
                          labelText: 'Qty *',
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
          child: const Text('Add Line Item'),
        ),
      ],
    );
  }
}

class _PlanningSelectionDialog extends StatefulWidget {
  final List<PlanningHeader> activePlannings;
  final Function(Set<String>) onConfirm;

  const _PlanningSelectionDialog({
    required this.activePlannings,
    required this.onConfirm,
  });

  @override
  State<_PlanningSelectionDialog> createState() => _PlanningSelectionDialogState();
}

class _PlanningSelectionDialogState extends State<_PlanningSelectionDialog> {
  final Set<String> _selectedItemIds = {};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Items from Planning'),
      content: SizedBox(
        width: 400,
        height: 350,
        child: ListView.builder(
          itemCount: widget.activePlannings.length,
          itemBuilder: (context, pIndex) {
            final planning = widget.activePlannings[pIndex];
            final pendingItems = planning.items
                .where((it) => it.status == PlanningItemStatus.pending)
                .toList();

            if (pendingItems.isEmpty) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: Text(
                    planning.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                ),
                ...pendingItems.map((pItem) {
                  final isChecked = _selectedItemIds.contains(pItem.id);
                  return CheckboxListTile(
                    dense: true,
                    value: isChecked,
                    title: Text(pItem.name),
                    subtitle: Text(
                      'Qty: ${pItem.qtyOrder} • Buy In: ${CurrencyFormatter.formatKHR(pItem.buyInPrice)}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _selectedItemIds.add(pItem.id);
                        } else {
                          _selectedItemIds.remove(pItem.id);
                        }
                      });
                    },
                  );
                }),
                const Divider(),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onConfirm(_selectedItemIds);
            Navigator.of(context).pop();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
          ),
          child: Text('Import (${_selectedItemIds.length}) Items'),
        ),
      ],
    );
  }
}

