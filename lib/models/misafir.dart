class Misafir {
  final String id;
  final String adSoyad;
  final String plaka;

  Misafir({
    required this.id,
    required this.adSoyad,
    required this.plaka,
  });

  factory Misafir.fromJson(Map<String, dynamic> json) {
    return Misafir(
      id: json['id']?.toString() ?? '',
      adSoyad: json['ad_soyad']?.toString() ?? '',
      plaka: (json['arac_plaka'] ?? json['plaka'])?.toString() ?? '',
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
