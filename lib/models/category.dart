class ProductCategory {
  final String id;
  final String name;

  ProductCategory({
    required this.id,
    required this.name,
  });

  ProductCategory copyWith({
    String? id,
    String? name,
  }) {
    return ProductCategory(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };

  factory ProductCategory.fromJson(Map<String, dynamic> json) => ProductCategory(
        id: json['id'],
        name: json['name'],
      );
}
