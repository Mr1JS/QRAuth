import 'dart:convert';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:pointycastle/export.dart';
import 'en_de.dart';
import 'package:bcrypt/bcrypt.dart';

var expireTokenTime; // track time for the expiration

const String url = "localhost:3001"; // my api host

var secure = const FlutterSecureStorage(); // initialise secure store

// ServerPUBkey as RSA Object
RSAPublicKey? serverRSPUBKey;

Future<String?> myres = getServerPUBKey(); // Server public key as RSA String

String serverEncodedPUBKey =
    encodePublicKeyToPem(serverRSPUBKey!, 1); // Encoded Server key to String

// client side Keys
var keyPair = computeRSAKeyPair(getSecureRandom()); // client generated keys

String clientPUBKey = encodePublicKeyToPem(keyPair.publicKey as RSAPublicKey,
    0); // convert client public key to String

// clientEncrypter to encrypt and decrypt the message
final clienteEncrypter = encrypt.Encrypter(encrypt.RSA(
  publicKey: keyPair.publicKey as RSAPublicKey,
  privateKey: keyPair.privateKey as RSAPrivateKey,
  encoding: encrypt.RSAEncoding.OAEP,
));

// serverEncrypter to encrypt and decrypt the message
var serverEncrypter = encrypt.Encrypter(encrypt.RSA(
  publicKey: serverRSPUBKey,
  encoding: encrypt.RSAEncoding.OAEP,
));

// ......
// AES encrypter
final aesKey = encrypt.Key.fromUtf8(dotenv.env['clientKey'] as String);

final iv = encrypt.IV.fromUtf8(dotenv.env['iv'] as String);

final aesEncrypter =
    encrypt.Encrypter(encrypt.AES(aesKey, mode: encrypt.AESMode.cbc));
// AES encrypter

//----
// Check if the ServerPUBKey and client public key are available
Future<int> syncKeys(url) async {
  final Uri urlPath = Uri.http(url, "api/");

  final plainText = {
    "c": clientPUBKey,
    "s": await secure.read(key: "serverPUBKey")
  };

  // ecnrypt the message for the server (with aes Encrypt)
  final encrypted = aesEncrypter.encrypt(jsonEncode(plainText), iv: iv);

  try {
    // http.post --> api/
    var response = await http.post(
      urlPath,
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'message': encrypted.base64}),
    );

    // decrypt the server message
    var res = aesEncrypter.decrypt(
        encrypt.Encrypted.from64(response.body.replaceAll('"', '')),
        iv: iv);

    print(res);

    // decrypt the message with RSA
    var result = decryptM(clienteEncrypter, res);

    if (result.startsWith('---', 0)) {
      // chek if we have a new public key from server and save it
      await secure.write(
        key: "serverPUBKey",
        value: result.toString().replaceAll("\\n", "\n").replaceAll("\\", ""),
      );

      watchKeys();
    }

    print(result);

    serverRSPUBKey = parsePublicKey(await secure
        .read(key: "serverPUBKey")
        .then((result) => result.toString()));

    return 400; // everything is ok --> sv
  } catch (_) {
    return 404; // error
  }
}

// Log back in --> api/login
Future<int> login(url, String u, String p) async {
  // make sure the serverRSPUBKey is parsed correctly ....
  await myres.then(
    (result) {
      serverRSPUBKey = parsePublicKey(result!);
    },
  );

  final Uri urlPath = Uri.http(url, "api/login");

  var userData = {'u': u, 'p': p};

  // encrypt message with RSA
  var encryptedData = encryptM(serverEncrypter, jsonEncode(userData));

  // http.post --> api/login
  var response = await http.post(
    urlPath,
    headers: {
      'Content-Type': 'application/json',
    },
    body: jsonEncode(
      {
        'message': encryptedData.base64,
      },
    ),
  );

  // derypt with RSA
  var result = decryptM(clienteEncrypter, response.body);

  // if user or password is wrong --> ! / ..
  if (result.startsWith('!', 0)) {
    print('User or Pass not correct');

    print(result);

    return 404;
  } else if (result.startsWith('..', 0)) {
    print('Error: $result');
    return 404;
  } else {
    // else save the new token
    await secure.write(key: "token", value: result);

    print(result);
    return 400;
  }
}

// Register for a new account --> api/register
void register(url, String u, String pass, {dynamic data}) async {
  await myres.then(
    (result) {
      serverRSPUBKey = parsePublicKey(result!);
    },
  );

  final Uri urlPath = Uri.http(url, "api/register");

  // hash the pass with 10 rounds
  var p = BCrypt.hashpw(pass, BCrypt.gensalt(logRounds: 10));

  final plainText = {'u': u, 'p': p, 'data': data};

  print(plainText);

  // encrypt with RSA
  final encrypted = encryptM(serverEncrypter, jsonEncode(plainText));

  var response = await http.post(
    urlPath,
    headers: {
      'Content-Type': 'application/json',
    },
    body: jsonEncode(
      {'message': encrypted.base64},
    ),
  );

  // decrypt with RSA
  var result = decryptM(clienteEncrypter, response.body);

  // uE --> user already in db
  if (result == "uE") {
    // user exists
    print('User is already in DB');

    // .. --> error found
  } else if (result.startsWith('..', 0)) {
    print("error : $result");

    // else save the token and log the user in
  } else {
    await secure.write(key: "token", value: result);

    print(result);
  }
}

// generate a new UUID and watch it --> api/generateUUID
// when UUID available --> api/generateUUID:UUID
Future<String> generateUUID(String url, {String? uuid}) async {
  await myres.then(
    (result) {
      serverRSPUBKey = parsePublicKey(result!);
    },
  );

  final urlPath = Uri.http(url, "api/generateUUID");

  // encrypt with RSA
  var encryptedData = encryptM(serverEncrypter, jsonEncode({'uuid': uuid}));

  var response = await http.post(
    urlPath,
    headers: {
      'Content-Type': 'application/json',
    },
    body: jsonEncode(
      {
        "message": encryptedData.base64,
      },
    ),
  );

  var responsefmt = jsonDecode(response.body);

  // if 'u' is in the response --> it has genarted a UUID
  if (responsefmt['u'] != null) {
    var result = decryptM(clienteEncrypter, responsefmt['u']);

    print('Success done got : $result ');

    expireTokenTime = DateTime.now().add(const Duration(minutes: 5));

    return result;

    // else --> 'g' is in the response that wait for DEVICE2 to log in
  } else {
    var result = decryptM(clienteEncrypter, responsefmt['g']);

    // ti --> timeout and UUID will be deleted
    if (result.startsWith('ti', 0)) {
      print('$result and currentTime $expireTokenTime');

      // else log in and save the token
    } else {
      secure.write(key: "token", value: result);

      print(result);
    }
    return result;
  }
}

// log from DEVICE2 the first DEVICE with QR-Code --> api/qr
void qr(String url, String uuid) async {
  await myres.then(
    (result) {
      serverRSPUBKey = parsePublicKey(result!);
    },
  );
  final urlPath = Uri.http(
    url,
    "api/qr",
    {
      "uuid": uuid,
    },
  );

  print(jsonEncode(
    {
      'uuid': uuid,
      'token': (await secure.read(key: "token"))?.replaceAll('"', ""),
    },
  ).length);

  // send token for first DEVICE
  var encryptedData = encryptM(
      serverEncrypter,
      jsonEncode(
        {
          'token': (await secure.read(key: "token"))?.replaceAll('"', ""),
        },
      ));

  var response = await http.post(
    urlPath,
    headers: {
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'message': encryptedData.base64,
    }),
  );

  // decrypt with RSA
  var result = decryptM(clienteEncrypter, response.body.replaceAll('"', ''));

  // .. --> found error
  if (result.startsWith('..', 0)) {
    print('error: $result');
  } else {
    // else success --> ts
    print(result);
  }
}

// USER is loged In
// get, delete and put (update) data using token

// get data from server --> api/getData
Future<void> getData(url) async {
  await myres.then(
    (result) {
      serverRSPUBKey = parsePublicKey(result!);
    },
  );
  final urlpath = Uri.http(url, 'api/getData');

  var encryptedData = encryptM(
    serverEncrypter,
    jsonEncode(
        {'token': (await secure.read(key: "token"))?.replaceAll('"', "")}),
  );

  secure.read(key: 'token').then(
        (value) => print(
          JwtDecoder.decode(value!)['id'],
        ),
      );

  // send only the token
  var response = await http.post(
    urlpath,
    headers: {
      'Content-Type': 'application/json',
    },
    body: jsonEncode({'message': encryptedData.base64}),
  );

  var result = decryptM(clienteEncrypter, response.body);

  if (result.startsWith('..', 0)) {
    print('here1');
    print('Error: $result');
  } else {
    print(jsonDecode(result));
  }
}

// update data --> api/update
Future<void> updateData(url, dynamic data) async {
  await myres.then(
    (result) {
      serverRSPUBKey = parsePublicKey(result!);
    },
  );
  final urlpath = Uri.http(url, 'api/update');

  var id;

  await getToken().then(
    (token) => id = JwtDecoder.decode(token!)['id'],
  );

  var encryptedData = encryptM(
    serverEncrypter,
    jsonEncode({
      'id': id,
      'data': data,
    }),
  );

  // send only the id and data as json
  var response = await http.put(
    urlpath,
    headers: {
      'Content-Type': 'application/json',
    },
    body: jsonEncode({'message': encryptedData.base64}),
  );

  var result = decryptM(clienteEncrypter, response.body);

  if (result.startsWith('..', 0)) {
    print('Error: $result');
  } else {
    print(result);
  }
}

// delete user from DB --> api/deleteData
Future<void> deleteData(url) async {
  await myres.then(
    (result) {
      serverRSPUBKey = parsePublicKey(result!);
    },
  );
  final urlpath = Uri.http(url, 'api/deleteData');

  var encryptedData = encryptM(
    serverEncrypter,
    jsonEncode({
      "token": (await secure.read(key: "token"))?.replaceAll('"', ""),
    }),
  );

  // send only the token
  var response = await http.delete(
    urlpath,
    headers: {
      'Content-Type': 'application/json',
    },
    body: jsonEncode({'message': encryptedData.base64}),
  );

  var result = decryptM(clienteEncrypter, response.body);

  if (result.startsWith('..', 0)) {
    print('Error: $result');
  } else {
    print(result);
  }
}
