import 'dart:async';

import 'package:auth_sec_app/auth/http_request.dart';
import 'package:auth_sec_app/auth/login_value_check.dart';
import 'package:auth_sec_app/screen/data_op.dart';
import 'package:auth_sec_app/screen/qr_scanner.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class DataPage extends StatefulWidget {
  const DataPage({
    super.key,
    required this.data,
  });

  final Future<Map<String, dynamic>> data;

  @override
  State<DataPage> createState() => _DataPageState();
}

class _DataPageState extends State<DataPage> {
  // change the UUID and QR button behaviour --> loading/ not loading
  final ValueNotifier<bool> _isLoadingUUID = ValueNotifier(false);
  final ValueNotifier<bool> _isLoadingQR = ValueNotifier(false);

  TextEditingController uuid = TextEditingController();

  // ValueNotifer if client has the UUID
  late final ValueNotifier<String> _isLoadingData = ValueNotifier<String>('');

  @override
  void dispose() {
    _isLoadingUUID.dispose();
    _isLoadingQR.dispose();
    uuid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('your Data'),
          backgroundColor: Colors.black54,
        ),
        body: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Center(
              // wait for the token id
              child: FutureBuilder(
                future: widget.data,
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("my Data: "),
                        Text(snapshot.data!['id']),
                      ],
                    );
                  } else {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }
                },
              ),
            ),
            Column(
              children: [
                SizedBox(
                  width: 300,
                  child: TextField(
                    controller: uuid,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: "UUID",
                      hintText: "Enter website UUID",
                      icon: Icon(Icons.qr_code),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                LoginValueCheck(
                  isLoading: _isLoadingQR,
                  callback: () async {
                    if (uuid.text.isEmpty) {
                      print("UUID empty");
                      return;
                    }

                    _isLoadingQR.value = true;

                    await syncKeys(url).then(
                      (value) {
                        if (value == 404) {
                          print("key error");
                        } else {
                          qr(
                            url,
                            uuid.text.trim(),
                          );
                        }
                      },
                    );

                    _isLoadingQR.value = false;
                  },
                  notLoadingText: const Text('grantUser'),
                  loadingText: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Text('grantingUser'),
                      CupertinoActivityIndicator(),
                    ],
                  ),
                ),
              ],
            ),

            // show QR-Code
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: ElevatedButton.icon(
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text("Scan Login QR"),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const QRScannerPage(),
                    ),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(10),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    CupertinoPageRoute(
                      builder: (context) => const DataOp(),
                    ),
                  );
                },
                child: const Text('DataOP'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
