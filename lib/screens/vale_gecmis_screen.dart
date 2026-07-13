import 'package:flutter/material.dart';
import '../models/vale_kayit.dart';
import '../services/supabase_service.dart';
import '../services/role_guard.dart';
import '../services/user_session.dart';

class ValeGecmisScreen extends StatefulWidget {
  const ValeGecmisScreen({super.key});

  @override
  State<ValeGecmisScreen> createState() => _ValeGecmisScreenState();
}

class _ValeGecmisScreenState extends State<ValeGecmisScreen>
    with RoleGuardMixin<ValeGecmisScreen> {
  @override
  Set<UserRole> get allowedRoles => const {UserRole.personel};

  final SupabaseService _supabaseService = SupabaseService();
  List<ValeKayit> _tumKayitlar = [];
  List<ValeKayit> _filtreliKayitlar = [];
  bool _isLoading = true;

  String _searchQuery = '';
  String _selectedFilter =
      'Tümü'; // 'Tümü', 'Üye', 'Misafir', 'Davetli', 'Tanımsız'

  @override
  void initState() {
    super.initState();
    if (allowedRoles.contains(UserSession.role) &&
        UserSession.isAuthenticated) {
      _verileriYukle();
    }
  }

  // Supabase'den geçmiş kayıtları çeker
  Future<void> _verileriYukle() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final kayitlar = await _supabaseService.gecmisKayitlariGetir();
      setState(() {
        _tumKayitlar = kayitlar;
        _filtreleriUygula();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Veriler yüklenirken hata oluştu: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Arama ve Kategori filtrelerini uygular
  void _filtreleriUygula() {
    setState(() {
      _filtreliKayitlar = _tumKayitlar.where((kayit) {
        // Plaka ile Arama
        final plakaEslesiyor =
            kayit.plaka.toLowerCase().contains(_searchQuery.toLowerCase());

        // Tip Filtresi
        bool tipEslesiyor = true;
        if (_selectedFilter != 'Tümü') {
          tipEslesiyor = kayit.kayitTipi == _selectedFilter;
        }

        return plakaEslesiyor && tipEslesiyor;
      }).toList();
    });
  }

  // Araç çıkış işlemini kaydeder
  Future<void> _cikisYap(ValeKayit kayit) async {
    if (kayit.id == null) return;

    try {
      await _supabaseService.cikisKaydet(kayit.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('${kayit.plaka} plakalı aracın çıkış saati kaydedildi.'),
          backgroundColor: Colors.blueGrey,
        ),
      );
      // Listeyi yenile
      _verileriYukle();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Çıkış kaydedilirken hata oluştu: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // Tarih ve saat formatlama yardımcısı (GG.AA.YYYY SA:DK)
  String _formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year;
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$day.$month.$year $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E293B);
    const accentColor = Color(0xFF6366F1);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Vale Geçmiş Kayıtları',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Arama Çubuğu ve Filtreler Bölümü
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              children: [
                // Arama Textfield
                TextField(
                  onChanged: (val) {
                    _searchQuery = val.trim();
                    _filtreleriUygula();
                  },
                  decoration: InputDecoration(
                    labelText: 'Plaka Ara',
                    hintText: 'Plaka yazın...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  ),
                ),
                const SizedBox(height: 12),
                // Yatay Filtre Çipleri
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: ['Tümü', 'Üye', 'Misafir', 'Davetli', 'Tanımsız']
                        .map((filterName) => Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: ChoiceChip(
                                label: Text(filterName),
                                selected: _selectedFilter == filterName,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() {
                                      _selectedFilter = filterName;
                                      _filtreleriUygula();
                                    });
                                  }
                                },
                                selectedColor: accentColor,
                                labelStyle: TextStyle(
                                  fontWeight: _selectedFilter == filterName
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: _selectedFilter == filterName
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
              ],
            ),
          ),

          // Liste Bölümü
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _verileriYukle,
                    child: _filtreliKayitlar.isEmpty
                        ? _buildBosEkran()
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            itemCount: _filtreliKayitlar.length,
                            itemBuilder: (context, index) {
                              return _buildValeKayitCard(
                                  _filtreliKayitlar[index]);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBosEkran() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
        const Icon(
          Icons.no_sim_outlined,
          size: 70,
          color: Colors.grey,
        ),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            'Kayıt bulunamadı',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
        ),
        const Center(
          child: Padding(
            padding: EdgeInsets.only(top: 4.0),
            child: Text(
              'Arama kriterlerinizi değiştirmeyi deneyebilirsiniz.',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildValeKayitCard(ValeKayit kayit) {
    // Kayıt türüne göre renk ve badge tasarımı
    Color typeColor;
    switch (kayit.kayitTipi) {
      case 'Üye':
        typeColor = Colors.green;
        break;
      case 'Misafir':
        typeColor = Colors.orange;
        break;
      case 'Davetli':
        typeColor = Colors.indigo;
        break;
      default:
        typeColor = Colors.grey;
    }

    final isInside = kayit.cikisZamani == null;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Üst Satır: Plaka, Tip ve İçeride/Dışarıda Durumu
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    // Plaka Gösterimi
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Text(
                        kayit.plaka,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Tip Çipi
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        kayit.kayitTipi,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: typeColor,
                        ),
                      ),
                    ),
                  ],
                ),

                // İçeride / Dışarıda Durum Göstergesi
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isInside
                        ? Colors.green.withValues(alpha: 0.1)
                        : Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isInside ? Colors.green : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isInside ? 'Tesisin İçinde' : 'Çıkış Yaptı',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isInside ? Colors.green : Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const Divider(height: 24, color: Color(0xFFE2E8F0)),

            // Tarih / Saat Detayları
            Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: Colors.blueGrey),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Giriş: ${_formatDateTime(kayit.girisZamani)}',
                        style: const TextStyle(
                            fontSize: 13, color: Color(0xFF475569)),
                      ),
                      if (!isInside) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Çıkış: ${_formatDateTime(kayit.cikisZamani!)}',
                          style:
                              TextStyle(fontSize: 13, color: Colors.red[400]),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            // Notlar Bölümü
            if (kayit.notlar != null && kayit.notlar!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.comment_outlined,
                        size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        kayit.notlar!,
                        style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                            fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Tesisin İçindeyse Çıkış Yapma Butonu
            if (isInside && kayit.id != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _cikisYap(kayit),
                icon: const Icon(Icons.logout, size: 16),
                label: const Text('Aracı Çıkart (Çıkış Saati Ekle)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
