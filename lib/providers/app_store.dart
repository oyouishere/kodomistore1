import 'package:flutter/foundation.dart';
import '../models/category.dart';
import '../models/supplier.dart';
import '../models/product.dart';
import '../models/planning.dart';
import '../models/invoice.dart';
import '../services/google_sheets_service.dart';

class AppStore extends ChangeNotifier {
  final List<ProductCategory> _categories = [];
  final List<Supplier> _suppliers = [];
  final List<Product> _products = [];
  final List<PlanningHeader> _plannings = [];
  final List<InvoiceHeader> _invoices = [];

  final GoogleSheetsService sheetsService = GoogleSheetsService();
  bool isLoadingFromCloud = false;

  AppStore() {
    if (!sheetsService.isConfigured) {
      _seedData();
    } else {
      loadFromGoogleSheets();
    }
  }

  // Getters
  List<ProductCategory> get categories => List.unmodifiable(_categories);
  List<Supplier> get suppliers => List.unmodifiable(_suppliers);
  List<Product> get products => List.unmodifiable(_products);
  List<PlanningHeader> get plannings => List.unmodifiable(_plannings);
  List<InvoiceHeader> get invoices => List.unmodifiable(_invoices);

  // Filtered planning: active planning items/sessions
  List<PlanningHeader> get activePlannings => _plannings.where((p) {
        return p.items.any((item) => item.status == PlanningItemStatus.pending);
      }).toList();

  ProductCategory? getCategoryById(String? id) {
    if (id == null) return null;
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  Supplier? getSupplierById(String? id) {
    if (id == null) return null;
    try {
      return _suppliers.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  Product? getProductById(String? id) {
    if (id == null) return null;
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  void setGoogleSheetsUrl(String url) {
    sheetsService.webAppUrl = url.trim();
    notifyListeners();
    loadFromGoogleSheets();
  }

  /// Load data from Google Sheets into local store
  Future<void> loadFromGoogleSheets() async {
    if (!sheetsService.isConfigured) return;

    isLoadingFromCloud = true;
    notifyListeners();

    final res = await sheetsService.fetchAllData();

    if (res != null && res['status'] == 'success' && res['data'] != null) {
      final data = res['data'] as Map<String, dynamic>;

      final rawCategories = data['categories'] as List? ?? [];
      final rawSuppliers = data['suppliers'] as List? ?? [];
      final rawProducts = data['products'] as List? ?? [];
      final rawPlannings = data['plannings'] as List? ?? [];
      final rawInvoices = data['invoices'] as List? ?? [];

      // If Google Sheet is empty on first run, populate seed data and upload to sheet
      if (rawCategories.isEmpty && rawProducts.isEmpty) {
        if (_categories.isEmpty && _products.isEmpty) {
          _seedData();
        }
        _uploadSeedDataToGoogleSheets();
      } else {
        _categories.clear();
        for (var c in rawCategories) {
          if (c is Map) {
            _categories.add(ProductCategory(
              id: c['id']?.toString() ?? '',
              name: c['name']?.toString() ?? '',
            ));
          }
        }

        _suppliers.clear();
        for (var s in rawSuppliers) {
          if (s is Map) {
            _suppliers.add(Supplier(
              id: s['id']?.toString() ?? '',
              name: s['name']?.toString() ?? '',
              phone: s['phone']?.toString().isEmpty == true
                  ? null
                  : s['phone']?.toString(),
              address: s['address']?.toString().isEmpty == true
                  ? null
                  : s['address']?.toString(),
              contactPerson: s['contactPerson']?.toString().isEmpty == true
                  ? null
                  : s['contactPerson']?.toString(),
              note: s['note']?.toString().isEmpty == true
                  ? null
                  : s['note']?.toString(),
            ));
          }
        }

        _products.clear();
        for (var p in rawProducts) {
          if (p is Map) {
            _products.add(Product(
              id: p['id']?.toString() ?? '',
              name: p['name']?.toString() ?? '',
              categoryId: p['categoryId']?.toString() ?? '',
              packing: p['packing']?.toString().isEmpty == true
                  ? null
                  : p['packing']?.toString(),
              size: p['size']?.toString().isEmpty == true
                  ? null
                  : p['size']?.toString(),
              supplierId: p['supplierId']?.toString().isEmpty == true
                  ? null
                  : p['supplierId']?.toString(),
              buyInPrice:
                  double.tryParse(p['buyInPrice']?.toString() ?? '0') ?? 0.0,
              wholesalePrice:
                  double.tryParse(p['wholesalePrice']?.toString() ?? '0') ?? 0.0,
              retailPrice:
                  double.tryParse(p['retailPrice']?.toString() ?? '0') ?? 0.0,
              lastInvoiceDate:
                  DateTime.tryParse(p['lastInvoiceDate']?.toString() ?? ''),
              priceTrend: _parsePriceTrend(p['priceTrend']?.toString()),
              photo: p['photo']?.toString(),
            ));
          }
        }

        _plannings.clear();
        for (var pl in rawPlannings) {
          if (pl is Map) {
            final rawItems = pl['items'] as List? ?? [];
            final items = <PlanningItem>[];
            for (var it in rawItems) {
              if (it is Map) {
                items.add(PlanningItem(
                  id: it['id']?.toString() ?? '',
                  no: int.tryParse(it['no']?.toString() ?? '1') ?? 1,
                  productId: it['productId']?.toString().isEmpty == true
                      ? null
                      : it['productId']?.toString(),
                  name: it['name']?.toString() ?? '',
                  categoryId: it['categoryId']?.toString().isEmpty == true
                      ? null
                      : it['categoryId']?.toString(),
                  packing: it['packing']?.toString().isEmpty == true
                      ? null
                      : it['packing']?.toString(),
                  size: it['size']?.toString().isEmpty == true
                      ? null
                      : it['size']?.toString(),
                  qtyOrder:
                      double.tryParse(it['qtyOrder']?.toString() ?? '0') ?? 0.0,
                  buyInPrice:
                      double.tryParse(it['buyInPrice']?.toString() ?? '0') ?? 0.0,
                  wholesalePrice:
                      double.tryParse(it['wholesalePrice']?.toString() ?? '0') ??
                          0.0,
                  retailPrice:
                      double.tryParse(it['retailPrice']?.toString() ?? '0') ?? 0.0,
                  status: _parsePlanningItemStatus(it['status']?.toString()),
                ));
              }
            }

            _plannings.add(PlanningHeader(
              id: pl['id']?.toString() ?? '',
              title: pl['title']?.toString() ?? '',
              dateCreated:
                  DateTime.tryParse(pl['dateCreated']?.toString() ?? '') ??
                      DateTime.now(),
              status: _parsePlanningStatus(pl['status']?.toString()),
              items: items,
            ));
          }
        }

        _invoices.clear();
        for (var inv in rawInvoices) {
          if (inv is Map) {
            final rawItems = inv['items'] as List? ?? [];
            final items = <InvoiceItem>[];
            for (var it in rawItems) {
              if (it is Map) {
                items.add(InvoiceItem(
                  id: it['id']?.toString() ?? '',
                  no: int.tryParse(it['no']?.toString() ?? '1') ?? 1,
                  productId: it['productId']?.toString().isEmpty == true
                      ? null
                      : it['productId']?.toString(),
                  planningItemId: it['planningItemId']?.toString().isEmpty == true
                      ? null
                      : it['planningItemId']?.toString(),
                  name: it['name']?.toString() ?? '',
                  categoryId: it['categoryId']?.toString().isEmpty == true
                      ? null
                      : it['categoryId']?.toString(),
                  packing: it['packing']?.toString().isEmpty == true
                      ? null
                      : it['packing']?.toString(),
                  size: it['size']?.toString().isEmpty == true
                      ? null
                      : it['size']?.toString(),
                  qty: double.tryParse(it['qty']?.toString() ?? '0') ?? 0.0,
                  buyInPrice:
                      double.tryParse(it['buyInPrice']?.toString() ?? '0') ?? 0.0,
                  wholesalePrice:
                      double.tryParse(it['wholesalePrice']?.toString() ?? '0') ??
                          0.0,
                  retailPrice:
                      double.tryParse(it['retailPrice']?.toString() ?? '0') ?? 0.0,
                  priceTrend: _parsePriceTrend(it['priceTrend']?.toString()),
                ));
              }
            }

            _invoices.add(InvoiceHeader(
              id: inv['id']?.toString() ?? '',
              invoiceNo: inv['invoiceNo']?.toString() ?? '',
              invoiceDate:
                  DateTime.tryParse(inv['invoiceDate']?.toString() ?? '') ??
                      DateTime.now(),
              supplierId: inv['supplierId']?.toString().isEmpty == true
                  ? null
                  : inv['supplierId']?.toString(),
              source: _parseInvoiceSource(inv['source']?.toString()),
              items: items,
            ));
          }
        }
      }
    }

    isLoadingFromCloud = false;
    notifyListeners();
  }

  void _uploadSeedDataToGoogleSheets() {
    for (var c in _categories) {
      sheetsService.saveCategory(c);
    }
    for (var s in _suppliers) {
      sheetsService.saveSupplier(s);
    }
    for (var p in _products) {
      sheetsService.saveProduct(p);
    }
    for (var pl in _plannings) {
      sheetsService.savePlanning(pl);
    }
    for (var inv in _invoices) {
      sheetsService.saveInvoice(inv);
    }
  }

  PriceTrend _parsePriceTrend(String? str) {
    if (str == 'up') return PriceTrend.up;
    if (str == 'down') return PriceTrend.down;
    if (str == 'same') return PriceTrend.same;
    return PriceTrend.none;
  }

  PlanningStatus _parsePlanningStatus(String? str) {
    if (str == 'ready') return PlanningStatus.ready;
    if (str == 'partiallyInvoiced') return PlanningStatus.partiallyInvoiced;
    if (str == 'completed') return PlanningStatus.completed;
    return PlanningStatus.draft;
  }

  PlanningItemStatus _parsePlanningItemStatus(String? str) {
    if (str == 'invoiced') return PlanningItemStatus.invoiced;
    return PlanningItemStatus.pending;
  }

  InvoiceSource _parseInvoiceSource(String? str) {
    if (str == 'fromPlanning') return InvoiceSource.fromPlanning;
    if (str == 'mixed') return InvoiceSource.mixed;
    return InvoiceSource.manual;
  }

  // CATEGORY OPERATIONS
  void addCategory(ProductCategory category) {
    _categories.add(category);
    sheetsService.saveCategory(category);
    notifyListeners();
  }

  void updateCategory(ProductCategory category) {
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index != -1) {
      _categories[index] = category;
      sheetsService.saveCategory(category);
      notifyListeners();
    }
  }

  bool deleteCategory(String id) {
    // Check if category is used by any product
    final isUsed = _products.any((p) => p.categoryId == id);
    if (isUsed) return false;
    _categories.removeWhere((c) => c.id == id);
    sheetsService.deleteCategory(id);
    notifyListeners();
    return true;
  }

  // SUPPLIER OPERATIONS
  void addSupplier(Supplier supplier) {
    _suppliers.add(supplier);
    sheetsService.saveSupplier(supplier);
    notifyListeners();
  }

  void updateSupplier(Supplier supplier) {
    final index = _suppliers.indexWhere((s) => s.id == supplier.id);
    if (index != -1) {
      _suppliers[index] = supplier;
      sheetsService.saveSupplier(supplier);
      notifyListeners();
    }
  }

  void deleteSupplier(String id) {
    _suppliers.removeWhere((s) => s.id == id);
    sheetsService.deleteSupplier(id);
    notifyListeners();
  }

  // PRODUCT OPERATIONS
  void addProduct(Product product) {
    _products.add(product);
    sheetsService.saveProduct(product);
    notifyListeners();
  }

  void updateProduct(Product product) {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _products[index] = product;
      sheetsService.saveProduct(product);
      notifyListeners();
    }
  }

  void deleteProduct(String id) {
    _products.removeWhere((p) => p.id == id);
    sheetsService.deleteProduct(id);
    notifyListeners();
  }

  // PLANNING OPERATIONS
  void addPlanning(PlanningHeader planning) {
    _plannings.insert(0, planning);
    sheetsService.savePlanning(planning);
    notifyListeners();
  }

  void updatePlanning(PlanningHeader planning) {
    final index = _plannings.indexWhere((p) => p.id == planning.id);
    if (index != -1) {
      _plannings[index] = planning;
      sheetsService.savePlanning(planning);
      notifyListeners();
    }
  }

  void deletePlanning(String id) {
    _plannings.removeWhere((p) => p.id == id);
    sheetsService.deletePlanning(id);
    notifyListeners();
  }

  // Get auto-fill prices for a product (most recent invoice values if available, else product master)
  Map<String, double> getProductAutoFillPrices(Product product) {
    // Find latest invoice item for this product
    for (final inv in _invoices) {
      for (final item in inv.items) {
        if (item.productId == product.id) {
          return {
            'buyInPrice': item.buyInPrice,
            'wholesalePrice': item.wholesalePrice,
            'retailPrice': item.retailPrice,
          };
        }
      }
    }
    return {
      'buyInPrice': product.buyInPrice,
      'wholesalePrice': product.wholesalePrice,
      'retailPrice': product.retailPrice,
    };
  }

  // INVOICE OPERATIONS
  void saveInvoice(InvoiceHeader draftInvoice) {
    final processedItems = <InvoiceItem>[];

    for (final item in draftInvoice.items) {
      PriceTrend trend = PriceTrend.same;

      if (item.productId != null) {
        final product = getProductById(item.productId);
        if (product != null) {
          // Compare new buy-in price to previous buy-in price
          final prevBuyIn = product.buyInPrice;
          if (item.buyInPrice > prevBuyIn) {
            trend = PriceTrend.up;
          } else if (item.buyInPrice < prevBuyIn) {
            trend = PriceTrend.down;
          } else {
            trend = PriceTrend.same;
          }

          // Update product master record with new prices and trend
          final updatedProduct = product.copyWith(
            buyInPrice: item.buyInPrice,
            wholesalePrice: item.wholesalePrice,
            retailPrice: item.retailPrice,
            lastInvoiceDate: draftInvoice.invoiceDate,
            priceTrend: trend,
          );
          updateProduct(updatedProduct);
        }
      }

      final processedItem = item.copyWith(priceTrend: trend);
      processedItems.add(processedItem);

      // If line comes from a planning item, mark planning item as invoiced
      if (item.planningItemId != null) {
        _markPlanningItemInvoiced(item.planningItemId!);
      }
    }

    final finalInvoice = draftInvoice.copyWith(items: processedItems);
    _invoices.insert(0, finalInvoice);
    sheetsService.saveInvoice(finalInvoice);

    // Update Planning statuses
    _recalculatePlanningStatuses();

    notifyListeners();
  }

  void _markPlanningItemInvoiced(String planningItemId) {
    for (int i = 0; i < _plannings.length; i++) {
      final header = _plannings[i];
      bool itemFound = false;
      final updatedItems = header.items.map((pItem) {
        if (pItem.id == planningItemId) {
          itemFound = true;
          return pItem.copyWith(status: PlanningItemStatus.invoiced);
        }
        return pItem;
      }).toList();

      if (itemFound) {
        _plannings[i] = header.copyWith(items: updatedItems);
      }
    }
  }

  void _recalculatePlanningStatuses() {
    for (int i = 0; i < _plannings.length; i++) {
      final header = _plannings[i];
      if (header.items.isEmpty) continue;

      final allInvoiced =
          header.items.every((it) => it.status == PlanningItemStatus.invoiced);
      final someInvoiced =
          header.items.any((it) => it.status == PlanningItemStatus.invoiced);

      PlanningStatus newStatus = header.status;
      if (allInvoiced) {
        newStatus = PlanningStatus.completed;
      } else if (someInvoiced) {
        newStatus = PlanningStatus.partiallyInvoiced;
      }

      _plannings[i] = header.copyWith(status: newStatus);
    }
  }

  // Get price history for a specific product
  List<Map<String, dynamic>> getPriceHistoryForProduct(String productId) {
    final history = <Map<String, dynamic>>[];
    for (final inv in _invoices) {
      for (final item in inv.items) {
        if (item.productId == productId) {
          history.add({
            'invoiceNo': inv.invoiceNo,
            'date': inv.invoiceDate,
            'supplier': getSupplierById(inv.supplierId)?.name ?? 'N/A',
            'buyInPrice': item.buyInPrice,
            'wholesalePrice': item.wholesalePrice,
            'retailPrice': item.retailPrice,
            'trend': item.priceTrend,
          });
        }
      }
    }
    history
        .sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return history;
  }

  // Initial Seed Data
  void _seedData() {
    // Categories
    final catBeverages = ProductCategory(id: 'cat_1', name: 'Beverages');
    final catSnacks =
        ProductCategory(id: 'cat_2', name: 'Snacks & Confectionery');
    final catDairy = ProductCategory(id: 'cat_3', name: 'Dairy & Eggs');
    final catPantry = ProductCategory(id: 'cat_4', name: 'Pantry & Grains');
    final catProduce = ProductCategory(id: 'cat_5', name: 'Fresh Produce');

    _categories.addAll([
      catBeverages,
      catSnacks,
      catDairy,
      catPantry,
      catProduce,
    ]);

    // Suppliers
    final supPhnomPenh = Supplier(
      id: 'sup_1',
      name: 'Phnom Penh Wholesale Mart',
      phone: '012 888 999',
      address: 'St. 271, Phnom Penh',
      contactPerson: 'Sokha Chan',
      note: 'Primary beverage and snack distributor',
    );
    final supAngkor = Supplier(
      id: 'sup_2',
      name: 'Angkor Agri Supply Co.',
      phone: '017 555 444',
      address: 'National Road 6, Siem Reap',
      contactPerson: 'Voleak Heng',
      note: 'Grains and fresh produce provider',
    );
    final supMekong = Supplier(
      id: 'sup_3',
      name: 'Mekong Import Export',
      phone: '023 123 456',
      address: 'Boeung Keng Kang, Phnom Penh',
      contactPerson: 'Dara Ros',
      note: 'Dairy and packaged food supplier',
    );

    _suppliers.addAll([supPhnomPenh, supAngkor, supMekong]);

    // Products
    final p1 = Product(
      id: 'prod_1',
      name: 'Angkor Beer Premium Can',
      categoryId: catBeverages.id,
      packing: 'Case',
      size: '24 x 330ml',
      supplierId: supPhnomPenh.id,
      buyInPrice: 52000,
      wholesalePrice: 58000,
      retailPrice: 62000,
      lastInvoiceDate: DateTime(2026, 8, 20),
      priceTrend: PriceTrend.up,
    );

    final p2 = Product(
      id: 'prod_2',
      name: 'Vital Premium Water',
      categoryId: catBeverages.id,
      packing: 'Pack',
      size: '12 x 500ml',
      supplierId: supPhnomPenh.id,
      buyInPrice: 10500,
      wholesalePrice: 12000,
      retailPrice: 14000,
      lastInvoiceDate: DateTime(2026, 8, 15),
      priceTrend: PriceTrend.same,
    );

    final p3 = Product(
      id: 'prod_3',
      name: 'Jasmine Fragrant Rice 5kg',
      categoryId: catPantry.id,
      packing: 'Bag',
      size: '5kg',
      supplierId: supAngkor.id,
      buyInPrice: 24500,
      wholesalePrice: 27000,
      retailPrice: 30000,
      lastInvoiceDate: DateTime(2026, 8, 25),
      priceTrend: PriceTrend.down,
    );

    final p4 = Product(
      id: 'prod_4',
      name: 'Dutch Lady Milk Full Cream',
      categoryId: catDairy.id,
      packing: 'Carton',
      size: '1L',
      supplierId: supMekong.id,
      buyInPrice: 6800,
      wholesalePrice: 7500,
      retailPrice: 8500,
      lastInvoiceDate: DateTime(2026, 8, 10),
      priceTrend: PriceTrend.up,
    );

    final p5 = Product(
      id: 'prod_5',
      name: 'Lay\'s Potato Chips Classic',
      categoryId: catSnacks.id,
      packing: 'Box',
      size: '12 x 50g',
      supplierId: supPhnomPenh.id,
      buyInPrice: 18000,
      wholesalePrice: 21000,
      retailPrice: 24000,
      lastInvoiceDate: DateTime(2026, 8, 18),
      priceTrend: PriceTrend.same,
    );

    final p6 = Product(
      id: 'prod_6',
      name: 'Fresh Kampot Pepper Black',
      categoryId: catProduce.id,
      packing: 'Bottle',
      size: '100g',
      supplierId: supAngkor.id,
      buyInPrice: 15000,
      wholesalePrice: 18000,
      retailPrice: 20000,
      lastInvoiceDate: DateTime(2026, 8, 22),
      priceTrend: PriceTrend.same,
    );

    _products.addAll([p1, p2, p3, p4, p5, p6]);

    // Past Invoices for price trends and history
    final inv1 = InvoiceHeader(
      id: 'inv_101',
      invoiceNo: 'INV-2026-001',
      invoiceDate: DateTime(2026, 7, 15),
      supplierId: supPhnomPenh.id,
      source: InvoiceSource.manual,
      items: [
        InvoiceItem(
          id: 'ii_1',
          no: 1,
          productId: p1.id,
          name: p1.name,
          categoryId: p1.categoryId,
          packing: p1.packing,
          size: p1.size,
          qty: 10,
          buyInPrice: 50000,
          wholesalePrice: 56000,
          retailPrice: 60000,
          priceTrend: PriceTrend.same,
        ),
        InvoiceItem(
          id: 'ii_2',
          no: 2,
          productId: p2.id,
          name: p2.name,
          categoryId: p2.categoryId,
          packing: p2.packing,
          size: p2.size,
          qty: 20,
          buyInPrice: 10500,
          wholesalePrice: 12000,
          retailPrice: 14000,
          priceTrend: PriceTrend.same,
        ),
      ],
    );

    final inv2 = InvoiceHeader(
      id: 'inv_102',
      invoiceNo: 'INV-2026-002',
      invoiceDate: DateTime(2026, 8, 20),
      supplierId: supPhnomPenh.id,
      source: InvoiceSource.manual,
      items: [
        InvoiceItem(
          id: 'ii_3',
          no: 1,
          productId: p1.id,
          name: p1.name,
          categoryId: p1.categoryId,
          packing: p1.packing,
          size: p1.size,
          qty: 15,
          buyInPrice: 52000,
          wholesalePrice: 58000,
          retailPrice: 62000,
          priceTrend: PriceTrend.up,
        ),
        InvoiceItem(
          id: 'ii_4',
          no: 2,
          productId: p5.id,
          name: p5.name,
          categoryId: p5.categoryId,
          packing: p5.packing,
          size: p5.size,
          qty: 8,
          buyInPrice: 18000,
          wholesalePrice: 21000,
          retailPrice: 24000,
          priceTrend: PriceTrend.same,
        ),
      ],
    );

    final inv3 = InvoiceHeader(
      id: 'inv_103',
      invoiceNo: 'INV-2026-003',
      invoiceDate: DateTime(2026, 8, 25),
      supplierId: supAngkor.id,
      source: InvoiceSource.manual,
      items: [
        InvoiceItem(
          id: 'ii_5',
          no: 1,
          productId: p3.id,
          name: p3.name,
          categoryId: p3.categoryId,
          packing: p3.packing,
          size: p3.size,
          qty: 25,
          buyInPrice: 24500,
          wholesalePrice: 27000,
          retailPrice: 30000,
          priceTrend: PriceTrend.down,
        ),
      ],
    );

    _invoices.addAll([inv3, inv2, inv1]);

    // Sample Planning Session
    final plan1 = PlanningHeader(
      id: 'plan_1',
      title: 'Weekly Restock – Late August',
      dateCreated: DateTime(2026, 8, 28),
      status: PlanningStatus.ready,
      items: [
        PlanningItem(
          id: 'pi_1',
          no: 1,
          productId: p1.id,
          name: p1.name,
          categoryId: p1.categoryId,
          packing: p1.packing,
          size: p1.size,
          qtyOrder: 20,
          buyInPrice: 52000,
          wholesalePrice: 58000,
          retailPrice: 62000,
          status: PlanningItemStatus.pending,
        ),
        PlanningItem(
          id: 'pi_2',
          no: 2,
          productId: p3.id,
          name: p3.name,
          categoryId: p3.categoryId,
          packing: p3.packing,
          size: p3.size,
          qtyOrder: 15,
          buyInPrice: 24500,
          wholesalePrice: 27000,
          retailPrice: 30000,
          status: PlanningItemStatus.pending,
        ),
        PlanningItem(
          id: 'pi_3',
          no: 3,
          productId: p4.id,
          name: p4.name,
          categoryId: p4.categoryId,
          packing: p4.packing,
          size: p4.size,
          qtyOrder: 30,
          buyInPrice: 6800,
          wholesalePrice: 7500,
          retailPrice: 8500,
          status: PlanningItemStatus.pending,
        ),
      ],
    );

    _plannings.add(plan1);
  }
}
