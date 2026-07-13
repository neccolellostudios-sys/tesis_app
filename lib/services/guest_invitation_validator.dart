import '../models/misafir_daveti.dart';

enum DavetDogrulamaDurumu {
  gecerli,
  bulunamadi,
  kullanilmis,
  iptal,
  suresiDolmus,
  gecersiz,
}

class DavetDogrulamaSonucu {
  final DavetDogrulamaDurumu durum;
  final MisafirDaveti? davet;

  const DavetDogrulamaSonucu(this.durum, {this.davet});

  bool get gecerli => durum == DavetDogrulamaDurumu.gecerli;

  String get mesaj {
    switch (durum) {
      case DavetDogrulamaDurumu.gecerli:
        return 'Davetiye doğrulandı.';
      case DavetDogrulamaDurumu.bulunamadi:
        return 'Bu koda ait bir davetiye bulunamadı.';
      case DavetDogrulamaDurumu.kullanilmis:
        return 'Bu davetiye daha önce kullanılmış.';
      case DavetDogrulamaDurumu.iptal:
        return 'Bu davetiye iptal edilmiş.';
      case DavetDogrulamaDurumu.suresiDolmus:
        return 'Bu davetiyenin süresi dolmuş.';
      case DavetDogrulamaDurumu.gecersiz:
        return 'Bu davetiye kullanıma uygun değil.';
    }
  }
}

class GuestInvitationValidator {
  GuestInvitationValidator._();

  static const _turkiyeUtcOffset = Duration(hours: 3);

  static DavetDogrulamaSonucu validate(
    MisafirDaveti? davet, {
    DateTime? now,
  }) {
    if (davet == null) {
      return const DavetDogrulamaSonucu(
        DavetDogrulamaDurumu.bulunamadi,
      );
    }

    if (davet.durum == 'geldi') {
      return DavetDogrulamaSonucu(
        DavetDogrulamaDurumu.kullanilmis,
        davet: davet,
      );
    }
    if (davet.durum == 'iptal') {
      return DavetDogrulamaSonucu(
        DavetDogrulamaDurumu.iptal,
        davet: davet,
      );
    }
    if (davet.durum != 'bekliyor') {
      return DavetDogrulamaSonucu(
        DavetDogrulamaDurumu.gecersiz,
        davet: davet,
      );
    }

    final ziyaretTarihi = _turkiyeTarihi(davet.ziyaretTarihi);
    final turkiyeBugun =
        _turkiyeTarihi((now ?? DateTime.now()).toIso8601String());
    if (ziyaretTarihi == null ||
        turkiyeBugun == null ||
        ziyaretTarihi.isBefore(turkiyeBugun)) {
      return DavetDogrulamaSonucu(
        DavetDogrulamaDurumu.suresiDolmus,
        davet: davet,
      );
    }

    return DavetDogrulamaSonucu(
      DavetDogrulamaDurumu.gecerli,
      davet: davet,
    );
  }

  static DateTime? _turkiyeTarihi(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;

    // Saat dilimi taşıyan değerler Türkiye'nin sabit UTC+3 saatine çevrilir.
    // Saat dilimi taşımayan DB tarihleri ise zaten yerel takvim tarihi sayılır.
    final turkey = parsed.isUtc || _hasTimeZone(value)
        ? parsed.toUtc().add(_turkiyeUtcOffset)
        : parsed;
    return DateTime.utc(turkey.year, turkey.month, turkey.day);
  }

  static bool _hasTimeZone(String value) {
    return RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false)
        .hasMatch(value.trim());
  }
}
