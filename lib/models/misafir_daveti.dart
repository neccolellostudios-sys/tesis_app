class MisafirDaveti {
  final String id;
  final String misafirAd;
  final String misafirSoyad;
  final String plaka;
  final String? ziyaretTarihi;
  final String? durum;
  final String? davetEdenUyeId;
  final String? notlar;

  MisafirDaveti({
    required this.id,
    required this.misafirAd,
    required this.misafirSoyad,
    required this.plaka,
    this.ziyaretTarihi,
    this.durum,
    this.davetEdenUyeId,
    this.notlar,
  });

  String get misafirAdSoyad => '$misafirAd $misafirSoyad'.trim();

  factory MisafirDaveti.fromJson(Map<String, dynamic> json) {
    return MisafirDaveti(
      id: json['id']?.toString() ?? '',
      misafirAd: json['misafir_ad']?.toString() ?? '',
      misafirSoyad: json['misafir_soyad']?.toString() ?? '',
      plaka: json['plaka']?.toString() ?? '',
      ziyaretTarihi: json['gelis_tarihi']?.toString() ?? json['ziyaret_tarihi']?.toString() ?? json['tarih']?.toString(),
      durum: json['durum']?.toString(),
      davetEdenUyeId: json['davet_eden_uye_id']?.toString(),
      notlar: json['notlar']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'misafir_ad': misafirAd,
      'misafir_soyad': misafirSoyad,
      'plaka': plaka,
      'ziyaret_tarihi': ziyaretTarihi,
      'durum': durum,
      'davet_eden_uye_id': davetEdenUyeId,
      'notlar': notlar,
    };
  }
}
