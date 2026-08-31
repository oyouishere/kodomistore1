import 'package:flutter/material.dart';
import '../models/product.dart';
import '../providers/app_store.dart';
import '../utils/currency_formatter.dart';
import '../utils/image_url_formatter.dart';
import '../widgets/price_trend_badge.dart';
import '../widgets/product_image_view.dart';
import 'product_detail_screen.dart';
import 'product_form_dialog.dart';

class HomeScreen extends StatefulWidget {
  final AppStore store;

  const HomeScreen({
    super.key,
    required this.store,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _searchQuery = '';
  String? _selectedCategoryId;
  String? _selectedSupplierId;
  String _sortBy = 'name_asc'; // name_asc, name_desc, price_high_low, price_low_high

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final categories = widget.store.categories;
        final suppliers = widget.store.suppliers;
        var productsList = widget.store.products;

        // Apply Search Filter
        if (_searchQuery.trim().isNotEmpty) {
          final query = _searchQuery.toLowerCase().trim();
          productsList = productsList
              .where((p) => p.name.toLowerCase().contains(query))
              .toList();
        }

        // Apply Category Filter
        if (_selectedCategoryId != null) {
          productsList = productsList
              .where((p) => p.categoryId == _selectedCategoryId)
              .toList();
        }

        // Apply Supplier Filter
        if (_selectedSupplierId != null) {
          productsList = productsList
              .where((p) => p.supplierId == _selectedSupplierId)
              .toList();
        }

        // Apply Sorting
        productsList = List.from(productsList);
        switch (_sortBy) {
          case 'name_asc':
            productsList.sort((a, b) => a.name.compareTo(b.name));
            break;
          case 'name_desc':
            productsList.sort((a, b) => b.name.compareTo(a.name));
            break;
          case 'price_high_low':
            productsList.sort((a, b) => b.buyInPrice.compareTo(a.buyInPrice));
            break;
          case 'price_low_high':
            productsList.sort((a, b) => a.buyInPrice.compareTo(b.buyInPrice));
            break;
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Ko Do Mi Store',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: widget.store.isLoadingFromCloud
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.sync),
                tooltip: 'Sync with Google Sheets',
                onPressed: widget.store.isLoadingFromCloud
                    ? null
                    : () {
                        widget.store.loadFromGoogleSheets();
                      },
              ),
              IconButton(
                icon: const Icon(Icons.add_box_outlined),
                tooltip: 'Add Product',
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => ProductFormDialog(store: widget.store),
                  );
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Search & Filter Header Bar
              Container(
                color: Colors.teal.shade50,
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    // Search Bar
                    TextField(
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Search products by name...',
                        prefixIcon: const Icon(Icons.search, color: Colors.teal),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                            vertical: 0, horizontal: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Filter Chips Row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          // Category Filter Dropdown
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.teal.shade200),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String?>(
                                value: _selectedCategoryId,
                                hint: const Text('Category: All',
                                    style: TextStyle(fontSize: 12)),
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.black87),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('Category: All'),
                                  ),
                                  ...categories.map((c) => DropdownMenuItem(
                                        value: c.id,
                                        child: Text(c.name),
                                      )),
                                ],
                                onChanged: (val) {
                                  setState(() {
                                    _selectedCategoryId = val;
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Supplier Filter Dropdown
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.teal.shade200),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String?>(
                                value: _selectedSupplierId,
                                hint: const Text('Supplier: All',
                                    style: TextStyle(fontSize: 12)),
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.black87),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('Supplier: All'),
                                  ),
                                  ...suppliers.map((s) => DropdownMenuItem(
                                        value: s.id,
                                        child: Text(s.name),
                                      )),
                                ],
                                onChanged: (val) {
                                  setState(() {
                                    _selectedSupplierId = val;
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Sort Dropdown
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.teal.shade200),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _sortBy,
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.black87),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'name_asc',
                                    child: Text('Sort: Name (A-Z)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'name_desc',
                                    child: Text('Sort: Name (Z-A)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'price_high_low',
                                    child: Text('Price: High to Low'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'price_low_high',
                                    child: Text('Price: Low to High'),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _sortBy = val;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Product Cards Grid / List
              Expanded(
                child: widget.store.isLoadingFromCloud &&
                        widget.store.products.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: Colors.teal),
                            SizedBox(height: 16),
                            Text(
                              'Loading catalog from Google Sheets...',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 14),
                            ),
                          ],
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          if (productsList.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: () async {
                          await widget.store.loadFromGoogleSheets();
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: SizedBox(
                            height: constraints.maxHeight > 200
                                ? constraints.maxHeight
                                : 300,
                            child: const Center(
                              child: Text(
                                'No products matching filters.',
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 16),
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    final crossAxisCount =
                        constraints.maxWidth > 600 ? 3 : 2;

                    return RefreshIndicator(
                      onRefresh: () async {
                        await widget.store.loadFromGoogleSheets();
                      },
                      child: GridView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(12),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio: 0.78,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: productsList.length,
                        itemBuilder: (context, index) {
                          final product = productsList[index];
                          final category = widget.store
                              .getCategoryById(product.categoryId);

                          return _buildProductCard(
                              context, product, category);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => ProductFormDialog(store: widget.store),
              );
            },
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Product'),
          ),
        );
      },
    );
  }

  Widget _buildProductCard(
      BuildContext context, Product product, dynamic category) {
    final imageUrl = ImageUrlFormatter.format(product.photo);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (ctx) => ProductDetailScreen(
                productId: product.id,
                store: widget.store,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Category tag + Trend badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        category?.name ?? 'Category',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal.shade900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  PriceTrendBadge(trend: product.priceTrend, compact: true),
                ],
              ),
              const SizedBox(height: 8),

              // Product Image / Visual Placeholder
              Expanded(
                child: ProductImageView(
                  photoUrl: product.photo,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
              const SizedBox(height: 6),

              // Product Name & Size
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              if (product.packing != null || product.size != null)
                Text(
                  '${product.packing ?? ''} ${product.size != null ? "• ${product.size}" : ""}'
                      .trim(),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              const Divider(height: 12),

              // 3 Price Rows (Buy In, Wholesale, Retail)
              _priceRow('Buy In:', CurrencyFormatter.formatKHR(product.buyInPrice),
                  Colors.red.shade700, true),
              _priceRow('Wholesale:',
                  CurrencyFormatter.formatKHR(product.wholesalePrice), Colors.black87, false),
              _priceRow('Retail:', CurrencyFormatter.formatKHR(product.retailPrice),
                  Colors.green.shade800, false),
            ],
          ),
        ),
      ),
    );
  }

  Widget _priceRow(String label, String amountStr, Color color, bool isBold) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            amountStr,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
