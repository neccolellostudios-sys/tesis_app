import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrTaraScreen extends StatefulWidget {
  const QrTaraScreen({super.key});

  @override
  State<QrTaraScreen> createState() => _QrTaraScreenState();
}

class _QrTaraScreenState extends State<QrTaraScreen> {
  bool _islendi = false;

  void _kodOkundu(BarcodeCapture capture) {
    if (_islendi) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final rawValue = barcodes.first.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    _islendi = true;
    Navigator.pop(context, rawValue);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('QR Kod Tara', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1E293B),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          MobileScanner(onDetect: _kodOkundu),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Text(
              'Davet QR kodunu çerçevenin içine hizalayın',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
