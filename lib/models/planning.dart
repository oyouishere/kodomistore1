enum PlanningStatus {
  draft,
  ready,
  partiallyInvoiced,
  completed;

  String get label {
    switch (this) {
      case PlanningStatus.draft:
        return 'Draft';
      case PlanningStatus.ready:
        return 'Ready';
      case PlanningStatus.partiallyInvoiced:
        return 'Partially Invoiced';
      case PlanningStatus.completed:
        return 'Completed';
    }
  }
}

enum PlanningItemStatus {
  pending,
  invoiced;

  String get label {
    switch (this) {
      case PlanningItemStatus.pending:
        return 'Pending';
      case PlanningItemStatus.invoiced:
        return 'Invoiced';
    }
  }
}

class PlanningItem {
  final String id;
  final int no;
  final String? productId;
  final String name;
  final String? categoryId;
  final String? packing;
  final String? size;
  final double qtyOrder;
  final double buyInPrice;
  final double wholesalePrice;
  final double retailPrice;
  final PlanningItemStatus status;

  PlanningItem({
    required this.id,
    required this.no,
    this.productId,
    required this.name,
    this.categoryId,
    this.packing,
    this.size,
    this.qtyOrder = 0,
    this.buyInPrice = 0,
    this.wholesalePrice = 0,
    this.retailPrice = 0,
    this.status = PlanningItemStatus.pending,
  });

  double get totalPurchasePrice => qtyOrder * buyInPrice;

  PlanningItem copyWith({
    String? id,
    int? no,
    String? productId,
    String? name,
    String? categoryId,
    String? packing,
    String? size,
    double? qtyOrder,
    double? buyInPrice,
    double? wholesalePrice,
    double? retailPrice,
    PlanningItemStatus? status,
  }) {
    return PlanningItem(
      id: id ?? this.id,
      no: no ?? this.no,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      packing: packing ?? this.packing,
      size: size ?? this.size,
      qtyOrder: qtyOrder ?? this.qtyOrder,
      buyInPrice: buyInPrice ?? this.buyInPrice,
      wholesalePrice: wholesalePrice ?? this.wholesalePrice,
      retailPrice: retailPrice ?? this.retailPrice,
      status: status ?? this.status,
    );
  }
}

class PlanningHeader {
  final String id;
  final String title;
  final DateTime dateCreated;
  final PlanningStatus status;
  final List<PlanningItem> items;

  PlanningHeader({
    required this.id,
    required this.title,
    required this.dateCreated,
    this.status = PlanningStatus.draft,
    this.items = const [],
  });

  double get totalAmount =>
      items.fold(0.0, (sum, item) => sum + item.totalPurchasePrice);

  PlanningHeader copyWith({
    String? id,
    String? title,
    DateTime? dateCreated,
    PlanningStatus? status,
    List<PlanningItem>? items,
  }) {
    return PlanningHeader(
      id: id ?? this.id,
      title: title ?? this.title,
      dateCreated: dateCreated ?? this.dateCreated,
      status: status ?? this.status,
      items: items ?? this.items,
    );
  }
}
