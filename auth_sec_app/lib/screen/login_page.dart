import 'package:auth_sec_app/auth/en_de.dart';
import 'package:auth_sec_app/auth/http_request.dart';
import 'package:auth_sec_app/auth/login_value_check.dart';
import 'package:auth_sec_app/screen/data.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.title});

  final String title;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  // Controllers for user and password field
  TextEditingController user = TextEditingController();
  TextEditingController pass = TextEditingController();

  bool _seePass = true; // hide and show password

  // ValueNotified to change the button from not loadig to loading
  final ValueNotifier<bool> _isLoadingRegister = ValueNotifier(false);
  final ValueNotifier<bool> _isLoadingLogin = ValueNotifier(false);
  final ValueNotifier<bool> _isLoadingDelete = ValueNotifier(false);

  @override
  void dispose() {
    _isLoadingRegister.dispose();
    _isLoadingLogin.dispose();
    _isLoadingDelete.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            const Text(
              'Log-In sample',
            ),

            // E-mail input
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextFormField(
                controller: user,
                autocorrect: false,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  icon: Icon(Icons.person),
                ),
                // validator: validateEmail,
              ),
            ),
            //...
            // password input
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextFormField(
                controller: pass,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                obscureText: _seePass,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  icon: const Icon(Icons.password),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() {
                      _seePass = !_seePass;
                    }),
                    icon: Icon(_seePass
                        ? Icons.remove_red_eye_outlined
                        : Icons.remove_red_eye),
                  ),
                ),
                // validator: _passwordValidator,
              ),
            ),
            //
            // row with login, register and delete button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // login button
                LoginValueCheck(
                  isLoading: _isLoadingLogin,
                  callback: () async {
                    late Future<Map<String, dynamic>> data; // save the token id

                    // if the form field (user+password) are valid
                    if (_formKey.currentState!.validate()) {
                      _isLoadingLogin.value = true; // unable the loging button

                      // check if token exists and is valid
                      await getToken().then(
                        (result) async {
                          // token is not valid
                          if (result == null ||
                              result.isEmpty ||
                              result.startsWith('Cannot', 0) ||
                              JwtDecoder.isExpired(result) == true) {
                            // sync key pairs client and server PUBKey
                            await syncKeys(url).then((value) async {
                              if (value == 404) {
                                print('got an error');
                                data = Future.value({'id': '-1'});
                              } else {
                                // login with user and password
                                await login(url, user.text, pass.text)
                                    .then((value) async {
                                  if (value == 404) {
                                    data = Future.value({'id': '-1'});
                                  } else {
                                    await getToken().then(
                                      (value) => data = Future.value(
                                        JwtDecoder.decode(value!),
                                      ),
                                    );
                                  }
                                });
                              }
                            });
                          } else {
                            // token is valid
                            data = Future.value(JwtDecoder.decode(result));
                          }

                          // able to press login button
                          _isLoadingLogin.value = false;

                          // go to the data page
                          if (context.mounted && (await data)['id'] != '-1') {
                            Navigator.push(
                              context,
                              CupertinoPageRoute(
                                builder: (context) => DataPage(
                                  data: data,
                                ),
                              ),
                            );
                          } else {
                            // if there is an error try again
                            print('done');
                          }
                        },
                      );
                    }
                  },
                  notLoadingText: const Text("login"),
                  loadingText: const Row(
                    children: [
                      Text('loading..'),
                      CupertinoActivityIndicator(),
                    ],
                  ),
                ),

                // register button
                LoginValueCheck(
                  isLoading: _isLoadingRegister,
                  callback: () async {
                    if (_formKey.currentState!.validate()) {
                      _isLoadingRegister.value =
                          true; // unable to press register button
                      await syncKeys(url).then((value) async {
                        if (value == 404) {
                          // got an error
                          print('got an error');
                        } else {
                          // register with user and password
                          print('1');
                          register(url, user.text, pass.text);
                        }
                      });

                      // able to press the register button
                      _isLoadingRegister.value = false;
                    }
                  },
                  notLoadingText: const Text('register'),
                  loadingText: const Row(
                    children: [
                      Text('registering'),
                      CupertinoActivityIndicator()
                    ],
                  ),
                ),

                // delete the token
                LoginValueCheck(
                  isLoading: _isLoadingDelete,
                  callback: () async {
                    secure.write(key: 'token', value: null);
                    print('done');
                  },
                  notLoadingText: const Text('delete'),
                  loadingText: const Row(
                    children: [
                      Text('deleting...'),
                      CupertinoActivityIndicator()
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // validate email
  String? validateEmail(String? value) {
    const pattern = r"(?:[a-z0-9!#$%&'*+/=?^_`{|}~-]+(?:\.[a-z0-9!#$%&'"
        r'*+/=?^_`{|}~-]+)*|"(?:[\x01-\x08\x0b\x0c\x0e-\x1f\x21\x23-\x5b\x5d-'
        r'\x7f]|\\[\x01-\x09\x0b\x0c\x0e-\x7f])*")@(?:(?:[a-z0-9](?:[a-z0-9-]*'
        r'[a-z0-9])?\.)+[a-z0-9](?:[a-z0-9-]*[a-z0-9])?|\[(?:(?:(2(5[0-5]|[0-4]'
        r'[0-9])|1[0-9][0-9]|[1-9]?[0-9]))\.){3}(?:(2(5[0-5]|[0-4][0-9])|1[0-9]'
        r'[0-9]|[1-9]?[0-9])|[a-z0-9-]*[a-z0-9]:(?:[\x01-\x08\x0b\x0c\x0e-\x1f\'
        r'x21-\x5a\x53-\x7f]|\\[\x01-\x09\x0b\x0c\x0e-\x7f])+)\])';
    final regex = RegExp(pattern);

    return value!.isEmpty || !regex.hasMatch(value)
        ? 'Enter a valid email address'
        : null;
  }

  // list of all password rules
  final List<Map<String, dynamic>> _passwordRules = [
    {'regex': RegExp(r'[A-Z]'), 'message': 'One uppercase letter'},
    {
      'regex': RegExp(r'[!@#\$%^&*(),.?":{}|<>]'),
      'message': 'One special character'
    },
    {'regex': RegExp(r'\d'), 'message': 'One number'},
    {'regex': RegExp(r'^.{8,32}$'), 'message': '8-32 characters'},
  ];

  // validate password
  String? _passwordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    // Loop through all password rules and return the first error message
    for (var rule in _passwordRules) {
      if (!rule['regex'].hasMatch(value)) {
        return rule['message'];
      }
    }
    return null;
  }
}
