import 'package:auth_sec_app/auth/http_request.dart';
import 'package:auth_sec_app/auth/login_value_check.dart';
import 'package:flutter/material.dart';

class DataOp extends StatefulWidget {
  const DataOp({super.key});

  @override
  State<DataOp> createState() => _DataOpState();
}

class _DataOpState extends State<DataOp> {
  final ValueNotifier<bool> _loadingGet = ValueNotifier(false);
  final ValueNotifier<bool> _loadingUpdate = ValueNotifier(false);
  final ValueNotifier<bool> _loadingDelete = ValueNotifier(false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // ... get
            LoginValueCheck(
              isLoading: _loadingGet,
              callback: () async {
                _loadingGet.value = true;

                await syncKeys(url).then((value) {
                  if (value == 404) {
                    print('error');
                  } else {
                    getData(url).then((value) {
                      _loadingGet.value = false;
                    });
                  }
                });

                _loadingGet.value = false;
              },
              notLoadingText: const Text('get'),
              loadingText: const Text('getting'),
            ),

            // .... update
            LoginValueCheck(
              isLoading: _loadingUpdate,
              callback: () async {
                _loadingUpdate.value = true;

                await syncKeys(url).then((value) {
                  if (value == 404) {
                    print('error');
                  } else {
                    updateData(url, {
                      "darkMode": false,
                      "camera": true,
                      "totalDrive": 12334,
                      "location": "paris.FR"
                    }).then((value) {
                      _loadingUpdate.value = false;
                    });
                  }
                });

                _loadingUpdate.value = false;
              },
              notLoadingText: const Text('update'),
              loadingText: const Text('updating'),
            ),

            //... delete
            LoginValueCheck(
              isLoading: _loadingDelete,
              callback: () async {
                _loadingDelete.value = true;

                await syncKeys(url).then((value) {
                  if (value == 404) {
                    print('error');
                  } else {
                    deleteData(url).then((value) {
                      _loadingDelete.value = false;
                    });
                  }
                });

                _loadingDelete.value = false;
              },
              notLoadingText: const Text('delete'),
              loadingText: const Text('deleting'),
            ),
          ],
        ),
      ),
    );
  }
}
