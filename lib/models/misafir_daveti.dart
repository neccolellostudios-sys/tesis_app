class MisafirDaveti {
  final String id;
  final String? davetEdenId;
  final String? davetEdenAd;
  final String misafirAd;
  final String misafirSoyad;
  final int? kisiSayisi;
  final String plaka;
  final String? gelisTarihi;
  final String? not;
  final String? durum;
  final String? createdAt;
  final String? davetEdenUyeId;

  MisafirDaveti({
    required this.id,
    this.davetEdenId,
    this.davetEdenAd,
    required this.misafirAd,
    required this.misafirSoyad,
    this.kisiSayisi,
    required this.plaka,
    this.gelisTarihi,
    this.not,
    this.durum,
    this.createdAt,
    this.davetEdenUyeId,
  });

  String get misafirAdSoyad => '$misafirAd $misafirSoyad'.trim();

  factory MisafirDaveti.fromJson(Map<String, dynamic> json) {
    return MisafirDaveti(
      id: json['id']?.toString() ?? '',
      davetEdenId: json['davet_eden_id']?.toString(),
      davetEdenAd: json['davet_eden_ad']?.toString(),
      misafirAd: json['misafir_ad']?.toString() ?? '',
      misafirSoyad: json['misafir_soyad']?.toString() ?? '',
      kisiSayisi: json['kisi_sayisi'] is int
          ? json['kisi_sayisi'] as int
          : int.tryParse(json['kisi_sayisi']?.toString() ?? ''),
      plaka: json['plaka']?.toString() ?? '',
      gelisTarihi: json['gelis_tarihi']?.toString() ?? json['tarih']?.toString(),
      not: json['not']?.toString() ?? json['notlar']?.toString(),
      durum: json['durum']?.toString(),
      createdAt: json['created_at']?.toString(),
      davetEdenUyeId: json['davet_eden_uye_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'davet_eden_id': davetEdenId,
      'davet_eden_ad': davetEdenAd,
      'misafir_ad': misafirAd,
      'misafir_soyad': misafirSoyad,
      'kisi_sayisi': kisiSayisi,
      'plaka': plaka,
      'gelis_tarihi': gelisTarihi,
      'not': not,
      'durum': durum,
      'created_at': createdAt,
      'davet_eden_uye_id': davetEdenUyeId,
    };
  }
}
