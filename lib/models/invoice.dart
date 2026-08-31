import 'product.dart';

enum InvoiceSource {
  manual,
  fromPlanning,
  mixed;

  String get label {
    switch (this) {
      case InvoiceSource.manual:
        return 'Manual';
      case InvoiceSource.fromPlanning:
        return 'From Planning';
      case InvoiceSource.mixed:
        return 'Mixed';
    }
  }
}

class InvoiceItem {
  final String id;
  final int no;
  final String? productId;
  final String? planningItemId;
  final String name;
  final String? categoryId;
  final String? packing;
  final String? size;
  final double qty;
  final double buyInPrice;
  final double wholesalePrice;
  final double retailPrice;
  final PriceTrend priceTrend;

  InvoiceItem({
    required this.id,
    required this.no,
    this.productId,
    this.planningItemId,
    required this.name,
    this.categoryId,
    this.packing,
    this.size,
    this.qty = 0,
    this.buyInPrice = 0,
    this.wholesalePrice = 0,
    this.retailPrice = 0,
    this.priceTrend = PriceTrend.none,
  });

  double get subtotal => qty * buyInPrice;

  InvoiceItem copyWith({
    String? id,
    int? no,
    String? productId,
    String? planningItemId,
    String? name,
    String? categoryId,
    String? packing,
    String? size,
    double? qty,
    double? buyInPrice,
    double? wholesalePrice,
    double? retailPrice,
    PriceTrend? priceTrend,
  }) {
    return InvoiceItem(
      id: id ?? this.id,
      no: no ?? this.no,
      productId: productId ?? this.productId,
      planningItemId: planningItemId ?? this.planningItemId,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      packing: packing ?? this.packing,
      size: size ?? this.size,
      qty: qty ?? this.qty,
      buyInPrice: buyInPrice ?? this.buyInPrice,
      wholesalePrice: wholesalePrice ?? this.wholesalePrice,
      retailPrice: retailPrice ?? this.retailPrice,
      priceTrend: priceTrend ?? this.priceTrend,
    );
  }
}

class InvoiceHeader {
  final String id;
  final String invoiceNo;
  final DateTime invoiceDate;
  final String? supplierId;
  final InvoiceSource source;
  final List<InvoiceItem> items;

  InvoiceHeader({
    required this.id,
    required this.invoiceNo,
    required this.invoiceDate,
    this.supplierId,
    this.source = InvoiceSource.manual,
    this.items = const [],
  });

  double get totalAmount => items.fold(0.0, (sum, item) => sum + item.subtotal);

  InvoiceHeader copyWith({
    String? id,
    String? invoiceNo,
    DateTime? invoiceDate,
    String? supplierId,
    InvoiceSource? source,
    List<InvoiceItem>? items,
  }) {
    return InvoiceHeader(
      id: id ?? this.id,
      invoiceNo: invoiceNo ?? this.invoiceNo,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      supplierId: supplierId ?? this.supplierId,
      source: source ?? this.source,
      items: items ?? this.items,
    );
  }
}
