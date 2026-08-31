class Supplier {
  final String id;
  final String name; // Required to save
  final String? phone;
  final String? address;
  final String? contactPerson;
  final String? note;

  Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    this.contactPerson,
    this.note,
  });

  Supplier copyWith({
    String? id,
    String? name,
    String? phone,
    String? address,
    String? contactPerson,
    String? note,
  }) {
    return Supplier(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      contactPerson: contactPerson ?? this.contactPerson,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'contactPerson': contactPerson,
        'note': note,
      };

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
        id: json['id'],
        name: json['name'],
        phone: json['phone'],
        address: json['address'],
        contactPerson: json['contactPerson'],
        note: json['note'],
      );
}
