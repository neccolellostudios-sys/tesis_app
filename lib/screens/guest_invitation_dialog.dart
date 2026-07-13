import 'package:flutter/material.dart';
import '../models/misafir_daveti.dart';
import '../services/supabase_service.dart';

Future<MisafirDaveti?> showGuestInvitationDialog(
  BuildContext context, {
  SupabaseService? service,
}) {
  return showDialog<MisafirDaveti>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _GuestInvitationDialog(
      service: service ?? SupabaseService(),
    ),
  );
}

class _GuestInvitationDialog extends StatefulWidget {
  final SupabaseService service;

  const _GuestInvitationDialog({required this.service});

  @override
  State<_GuestInvitationDialog> createState() => _GuestInvitationDialogState();
}

class _GuestInvitationDialogState extends State<_GuestInvitationDialog> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _dogrula() async {
    final kod = _controller.text.trim();
    if (kod.isEmpty) {
      setState(() => _error = 'Lütfen davetiye kodunu girin.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final sonuc = await widget.service.misafirDavetiniDogrula(kod);
      if (!mounted) return;
      if (sonuc.gecerli) {
        Navigator.pop(context, sonuc.davet);
      } else {
        setState(() => _error = sonuc.mesaj);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Davetiye doğrulanamadı. Lütfen bağlantınızı kontrol edin.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.confirmation_number_outlined, color: Color(0xFF6366F1)),
          SizedBox(width: 10),
          Expanded(child: Text('Davetiye Kodunu Doğrula')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Size iletilen davetiye kodunu aşağıya girin.'),
          const SizedBox(height: 16),
          TextField(
            key: const Key('guest-invitation-code'),
            controller: _controller,
            enabled: !_loading,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _loading ? null : _dogrula(),
            decoration: InputDecoration(
              labelText: 'Davetiye Kodu',
              prefixIcon: const Icon(Icons.qr_code_2),
              errorText: _error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          key: const Key('verify-guest-invitation'),
          onPressed: _loading ? null : _dogrula,
          child: _loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Doğrula'),
        ),
      ],
    );
  }
}
