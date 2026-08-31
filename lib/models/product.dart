enum PriceTrend {
  up,
  down,
  same,
  none;

  String get symbol {
    switch (this) {
      case PriceTrend.up:
        return '▲';
      case PriceTrend.down:
        return '▼';
      case PriceTrend.same:
        return '–';
      case PriceTrend.none:
        return '–';
    }
  }

  String get label {
    switch (this) {
      case PriceTrend.up:
        return 'Up';
      case PriceTrend.down:
        return 'Down';
      case PriceTrend.same:
        return 'Same';
      case PriceTrend.none:
        return 'New';
    }
  }
}

class Product {
  final String id;
  final String? photo; // Asset name or path/icon key
  final String name;
  final String categoryId; // Mandatory per Setting rules
  final String? packing; // e.g. Box, Bag, Bottle
  final String? size; // e.g. 500g, 1L
  final String? supplierId;
  final double buyInPrice; // Latest cost; auto-updates from newest invoice
  final double wholesalePrice;
  final double retailPrice;
  final DateTime? lastInvoiceDate;
  final PriceTrend priceTrend;

  Product({
    required this.id,
    this.photo,
    required this.name,
    required this.categoryId,
    this.packing,
    this.size,
    this.supplierId,
    this.buyInPrice = 0.0,
    this.wholesalePrice = 0.0,
    this.retailPrice = 0.0,
    this.lastInvoiceDate,
    this.priceTrend = PriceTrend.none,
  });

  Product copyWith({
    String? id,
    String? photo,
    String? name,
    String? categoryId,
    String? packing,
    String? size,
    String? supplierId,
    double? buyInPrice,
    double? wholesalePrice,
    double? retailPrice,
    DateTime? lastInvoiceDate,
    PriceTrend? priceTrend,
  }) {
    return Product(
      id: id ?? this.id,
      photo: photo ?? this.photo,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      packing: packing ?? this.packing,
      size: size ?? this.size,
      supplierId: supplierId ?? this.supplierId,
      buyInPrice: buyInPrice ?? this.buyInPrice,
      wholesalePrice: wholesalePrice ?? this.wholesalePrice,
      retailPrice: retailPrice ?? this.retailPrice,
      lastInvoiceDate: lastInvoiceDate ?? this.lastInvoiceDate,
      priceTrend: priceTrend ?? this.priceTrend,
    );
  }
}
