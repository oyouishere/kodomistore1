import 'package:flutter/material.dart';
import '../models/category.dart';
import '../models/supplier.dart';
import '../providers/app_store.dart';

class SettingsScreen extends StatefulWidget {
  final AppStore store;

  const SettingsScreen({
    super.key,
    required this.store,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TextEditingController _urlController;
  bool _isTesting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _urlController = TextEditingController(
      text: widget.store.sheetsService.webAppUrl,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _showCategoryDialog([ProductCategory? catToEdit]) {
    final nameController =
        TextEditingController(text: catToEdit?.name ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(catToEdit == null ? 'Add Category' : 'Edit Category'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Category Name * (Required)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;

              if (catToEdit != null) {
                widget.store.updateCategory(catToEdit.copyWith(name: name));
              } else {
                widget.store.addCategory(
                  ProductCategory(
                    id: 'cat_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                  ),
                );
              }
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showSupplierDialog([Supplier? supToEdit]) {
    final formKey = GlobalKey<FormState>();
    final nameController =
        TextEditingController(text: supToEdit?.name ?? '');
    final phoneController =
        TextEditingController(text: supToEdit?.phone ?? '');
    final addressController =
        TextEditingController(text: supToEdit?.address ?? '');
    final contactController =
        TextEditingController(text: supToEdit?.contactPerson ?? '');
    final noteController =
        TextEditingController(text: supToEdit?.note ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(supToEdit == null ? 'Add Supplier' : 'Edit Supplier'),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Supplier Name * (Required)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Supplier name is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: contactController,
                    decoration: const InputDecoration(
                      labelText: 'Contact Person (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressController,
                    decoration: const InputDecoration(
                      labelText: 'Address (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Note (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;

              final supplier = Supplier(
                id: supToEdit?.id ??
                    'sup_${DateTime.now().millisecondsSinceEpoch}',
                name: nameController.text.trim(),
                phone: phoneController.text.trim().isEmpty
                    ? null
                    : phoneController.text.trim(),
                contactPerson: contactController.text.trim().isEmpty
                    ? null
                    : contactController.text.trim(),
                address: addressController.text.trim().isEmpty
                    ? null
                    : addressController.text.trim(),
                note: noteController.text.trim().isEmpty
                    ? null
                    : noteController.text.trim(),
              );

              if (supToEdit != null) {
                widget.store.updateSupplier(supplier);
              } else {
                widget.store.addSupplier(supplier);
              }
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save Supplier'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final categories = widget.store.categories;
        final suppliers = widget.store.suppliers;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Settings & Integrations',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              tabs: const [
                Tab(icon: Icon(Icons.category), text: 'Categories'),
                Tab(icon: Icon(Icons.store), text: 'Suppliers'),
                Tab(icon: Icon(Icons.cloud_sync), text: 'Google Sheets'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              // Categories Tab
              Scaffold(
                body: RefreshIndicator(
                  onRefresh: () async {
                    await widget.store.loadFromGoogleSheets();
                  },
                  child: categories.isEmpty
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: SizedBox(
                            height: MediaQuery.of(context).size.height * 0.7,
                            child: const Center(
                              child: Text('No categories added yet.'),
                            ),
                          ),
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(12),
                          itemCount: categories.length,
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            final productCount = widget.store.products
                                .where((p) => p.categoryId == cat.id)
                                .length;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.teal.shade100,
                                  child: Text(
                                    cat.name[0].toUpperCase(),
                                    style: TextStyle(
                                      color: Colors.teal.shade900,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  cat.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text('$productCount products linked'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.teal),
                                      onPressed: () =>
                                          _showCategoryDialog(cat),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          color: Colors.red),
                                      onPressed: () {
                                        final success = widget.store
                                            .deleteCategory(cat.id);
                                        if (!success) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                  'Cannot delete category currently linked to existing products.'),
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                floatingActionButton: FloatingActionButton.extended(
                  onPressed: () => _showCategoryDialog(),
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Category'),
                ),
              ),

              // Suppliers Tab
              Scaffold(
                body: RefreshIndicator(
                  onRefresh: () async {
                    await widget.store.loadFromGoogleSheets();
                  },
                  child: suppliers.isEmpty
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: SizedBox(
                            height: MediaQuery.of(context).size.height * 0.7,
                            child: const Center(
                              child: Text('No suppliers added yet.'),
                            ),
                          ),
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(12),
                          itemCount: suppliers.length,
                          itemBuilder: (context, index) {
                            final sup = suppliers[index];

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.orange.shade100,
                                  child: Text(
                                    sup.name[0].toUpperCase(),
                                    style: TextStyle(
                                      color: Colors.orange.shade900,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  sup.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (sup.phone != null)
                                      Text('Phone: ${sup.phone}'),
                                    if (sup.contactPerson != null)
                                      Text('Contact: ${sup.contactPerson}'),
                                    if (sup.address != null)
                                      Text('Address: ${sup.address}'),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.teal),
                                      onPressed: () =>
                                          _showSupplierDialog(sup),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          color: Colors.red),
                                      onPressed: () {
                                        widget.store.deleteSupplier(sup.id);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                floatingActionButton: FloatingActionButton.extended(
                  onPressed: () => _showSupplierDialog(),
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Supplier'),
                ),
              ),

              // Google Sheets Tab
              RefreshIndicator(
                onRefresh: () async {
                  await widget.store.loadFromGoogleSheets();
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.cloud_done,
                                      color: Colors.teal, size: 28),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Google Sheets Web App Integration',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 20),
                              const Text(
                                'Paste your deployed Google Apps Script Web App URL below to automatically sync Products, Categories, Suppliers, Planning lists, and Invoices with Google Sheets.',
                                style: TextStyle(fontSize: 13),
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: _urlController,
                                decoration: const InputDecoration(
                                  labelText: 'Google Apps Script Web App URL',
                                  hintText:
                                      'https://script.google.com/macros/s/.../exec',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.link),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        final url =
                                            _urlController.text.trim();
                                        widget.store.setGoogleSheetsUrl(url);
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'Google Sheets URL saved successfully!'),
                                            backgroundColor: Colors.teal,
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.teal,
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: const Icon(Icons.save),
                                      label: const Text('Save URL'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _isTesting
                                          ? null
                                          : () async {
                                              setState(() {
                                                _isTesting = true;
                                              });
                                              final url =
                                                  _urlController.text.trim();
                                              widget.store
                                                  .setGoogleSheetsUrl(url);
                                              final result = await widget
                                                  .store.sheetsService
                                                  .fetchAllData();

                                              setState(() {
                                                _isTesting = false;
                                              });

                                              final isSuccess = result != null &&
                                                  result['status'] == 'success';

                                              if (!context.mounted) return;

                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(isSuccess
                                                      ? 'Connected successfully to Google Sheets!'
                                                      : 'Failed to connect to Google Sheets Web App.'),
                                                  backgroundColor: isSuccess
                                                      ? Colors.green
                                                      : Colors.red,
                                                ),
                                              );
                                            },
                                      icon: _isTesting
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child:
                                                  CircularProgressIndicator(
                                                      strokeWidth: 2),
                                            )
                                          : const Icon(Icons.sync),
                                      label: Text(_isTesting
                                          ? 'Testing...'
                                          : 'Test Sync'),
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
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
