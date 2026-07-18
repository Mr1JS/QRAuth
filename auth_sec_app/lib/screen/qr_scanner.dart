import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../auth/http_request.dart';

class QRScannerPage extends StatefulWidget {
  const QRScannerPage({super.key});

  @override
  State<QRScannerPage> createState() => _QRScannerPageState();
}

class _QRScannerPageState extends State<QRScannerPage> {
  bool done = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan Login QR"),
      ),
      body: MobileScanner(
        onDetect: (capture) async {
          if (done) return;

          final List<Barcode> barcodes = capture.barcodes;

          for (final barcode in barcodes) {
            final String? uuid = barcode.rawValue;

            if (uuid != null) {
              done = true;

              print("UUID: $uuid");

              // dein vorhandener qr() Aufruf
              qr(url, uuid);

              Navigator.pop(context);
            }
          }
        },
      ),
    );
  }
}
