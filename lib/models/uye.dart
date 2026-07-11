class Uye {
  final String id;
  final String adSoyad;
  final String plaka;

  Uye({
    required this.id,
    required this.adSoyad,
    required this.plaka,
  });

  factory Uye.fromJson(Map<String, dynamic> json) {
    return Uye(
      id: json['id']?.toString() ?? '',
      adSoyad: json['ad_soyad']?.toString() ?? '',
      plaka: (json['plate'] ?? json['plaka'])?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ad_soyad': adSoyad,
      'plaka': plaka,
    };
  }
}
