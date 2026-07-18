import 'package:auth_sec_app/auth/http_request.dart';
import 'package:auth_sec_app/screen/login_page.dart';
// import 'package:auth_sec_app/screen/the_map/flutter_map_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // check if the serverPUBKey is in the secure storage
  secure.containsKey(key: 'serverPUBKey').then((result) {
    if (result == false) {
      secure.write(key: 'token', value: null);
      secure.write(key: 'serverPUBKey', value: null);
    }
  });
  await dotenv.load(fileName: '.env');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorSchemeSeed: Colors.blueAccent,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0x00000000),
        brightness: Brightness.dark,
      ),
      home: const LoginPage(title: 'Flutter Demo Home Page'),
    );
  }
}
