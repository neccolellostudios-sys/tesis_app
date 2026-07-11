class ValeKayit {
  final String? id;
  final String plaka;
  final DateTime girisZamani;
  final DateTime? cikisZamani;
  final String kayitTipi; // e.g. 'Üye', 'Misafir', 'Davetli', 'Tanımsız'
  final String? notlar;

  ValeKayit({
    this.id,
    required this.plaka,
    required this.girisZamani,
    this.cikisZamani,
    required this.kayitTipi,
    this.notlar,
  });

  factory ValeKayit.fromJson(Map<String, dynamic> json) {
    final String rawTipi = json['kayit_tipi']?.toString() ?? 'tanimsiz';
    String displayTipi = 'Tanımsız';
    if (rawTipi == 'uye') {
      displayTipi = 'Üye';
    } else if (rawTipi == 'misafir') {
      displayTipi = 'Misafir';
    } else if (rawTipi == 'davetli') {
      displayTipi = 'Davetli';
    }

    return ValeKayit(
      id: json['id']?.toString(),
      plaka: json['plaka']?.toString() ?? '',
      girisZamani: json['giris_zamani'] != null
          ? DateTime.parse(json['giris_zamani'])
          : DateTime.now(),
      cikisZamani: json['cikis_zamani'] != null
          ? DateTime.parse(json['cikis_zamani'])
          : null,
      kayitTipi: displayTipi,
      notlar: json['notlar']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    String dbTipi = 'tanimsiz';
    if (kayitTipi == 'Üye') {
      dbTipi = 'uye';
    } else if (kayitTipi == 'Misafir') {
      dbTipi = 'misafir';
    } else if (kayitTipi == 'Davetli') {
      dbTipi = 'davetli';
    }

    return {
      if (id != null) 'id': id,
      'plaka': plaka,
      'giris_zamani': girisZamani.toIso8601String(),
      'cikis_zamani': cikisZamani?.toIso8601String(),
      'kayit_tipi': dbTipi,
      'notlar': notlar,
    };
  }
}
