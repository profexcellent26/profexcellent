class SchoolInfoModel {
  const SchoolInfoModel({
    required this.name,
    this.logo,
    this.address,
    this.phone,
    this.email,
    this.website,
  });

  final String name;
  final String? logo;
  final String? address;
  final String? phone;
  final String? email;
  final String? website;

  factory SchoolInfoModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    return SchoolInfoModel(
      name: '${data['name'] ?? ''}',
      logo: data['logo']?.toString(),
      address: data['address']?.toString(),
      phone: data['phone']?.toString(),
      email: data['email']?.toString(),
      website: data['website']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'logo': logo?.trim(),
        'address': address?.trim(),
        'phone': phone?.trim(),
        'email': email?.trim(),
        'website': website?.trim(),
      };
}

