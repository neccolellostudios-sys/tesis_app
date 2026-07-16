import 'package:flutter/material.dart';
import 'supabase_service.dart';
import 'guest_invitation_validator.dart';
import '../models/misafir_daveti.dart';

class QrVerificationHelper {
  QrVerificationHelper._();

  static Future<void> verifyAndShowDialog({
    required BuildContext context,
    required String kod,
    required SupabaseService supabaseService,
    required VoidCallback onSuccess,
  }) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return _QrVerificationDialog(
          kod: kod,
          supabaseService: supabaseService,
          onSuccess: onSuccess,
        );
      },
    );
  }
}

class _QrVerificationDialog extends StatefulWidget {
  final String kod;
  final SupabaseService supabaseService;
  final VoidCallback onSuccess;

  const _QrVerificationDialog({
    required this.kod,
    required this.supabaseService,
    required this.onSuccess,
  });

  @override
  State<_QrVerificationDialog> createState() => _QrVerificationDialogState();
}

class _QrVerificationDialogState extends State<_QrVerificationDialog> {
  bool _isLoading = true;
  DavetDogrulamaSonucu? _dogrulamaSonucu;
  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _dogrula();
  }

  Future<void> _dogrula() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final sonuc = await widget.supabaseService.misafirDavetiniDogrula(widget.kod);
      if (mounted) {
        setState(() {
          _dogrulamaSonucu = sonuc;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _onayla(MisafirDaveti davet) async {
    setState(() {
      _isProcessing = true;
    });

    try {
      // 1. Giriş kaydını oluştur
      await widget.supabaseService.girisKaydet(
        plaka: davet.plaka,
        kayitTipi: 'Davetli',
        notlar: 'QR Giriş: ${davet.id}',
      );
      // 2. Davet durumunu güncelle
      await widget.supabaseService.davetDurumGuncelle(davet.id, 'geldi');

      if (mounted) {
        Navigator.pop(context); // Diyaloğu kapat
        widget.onSuccess(); // Başarı callback'ini tetikle
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${davet.plaka} plakalı araç giriş kaydı başarıyla oluşturuldu.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kayıt esnasında bir hata oluştu: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: const SizedBox(
          height: 120,
          child: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Column(
          children: [
            Icon(Icons.error_outline, color: Colors.redAccent, size: 64),
            SizedBox(height: 16),
            Text(
              'HATA',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent),
            ),
          ],
        ),
        content: Text(
          'Davetiye sorgulanırken hata oluştu: $_errorMessage',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      );
    }

    final sonuc = _dogrulamaSonucu!;
    final davet = sonuc.davet;
    final isGecerli = sonuc.gecerli;

    final primaryColor = isGecerli ? Colors.green : Colors.redAccent;
    final iconData = isGecerli ? Icons.check_circle_outline : Icons.cancel_outlined;
    final statusTitle = isGecerli ? 'GEÇERLİ DAVETİYE' : 'GEÇERSİZ DAVETİYE';

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: Column(
        children: [
          Icon(iconData, color: primaryColor, size: 64),
          const SizedBox(height: 16),
          Text(
            statusTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (davet != null) ...[
              const Divider(),
              const SizedBox(height: 8),
              _buildDetailRow('Misafir:', davet.misafirAdSoyad),
              _buildDetailRow('Plaka:', davet.plaka),
              if (davet.gelisTarihi != null)
                _buildDetailRow('Tarih:', _formatDate(davet.gelisTarihi!)),
              if (davet.not != null)
                _buildDetailRow('Saat/Not:', davet.not!),
              if (davet.davetEdenAd != null)
                _buildDetailRow('Davet Eden:', davet.davetEdenAd!),
              const SizedBox(height: 8),
            ],
            const Divider(),
            const SizedBox(height: 8),
            Text(
              sonuc.mesaj,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      actions: [
        if (isGecerli && davet != null)
          ElevatedButton(
            onPressed: _isProcessing ? null : () => _onayla(davet),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isProcessing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Girişi Onayla & Kaydet'),
          ),
        TextButton(
          onPressed: _isProcessing ? null : () => Navigator.pop(context),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF64748B),
          ),
          child: Text(isGecerli ? 'İptal' : 'Kapat'),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String isoTarih) {
    try {
      final dt = DateTime.parse(isoTarih);
      final day = dt.day.toString().padLeft(2, '0');
      final month = dt.month.toString().padLeft(2, '0');
      return '$day.$month.${dt.year}';
    } catch (_) {
      return isoTarih;
    }
  }
}
