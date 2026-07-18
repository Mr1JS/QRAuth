import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:asn1lib/asn1lib.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:pointycastle/export.dart';
import 'http_request.dart';
import 'dart:async';

// get ServerPUBKey from teh Device
Future<String?> getServerPUBKey() async {
  return await secure.read(key: "serverPUBKey");
}

// get Token from teh Device
Future<String?> getToken() async {
  return await secure.read(key: "token");
}

//------
// RSAPublicKey to a String
String encodePublicKeyToPem(RSAPublicKey publicKey, int n) {
  var topLevel = ASN1Sequence();

  topLevel.add(ASN1Integer(publicKey.modulus!));
  topLevel.add(ASN1Integer(publicKey.exponent!));

  var dataBase64 = base64.encode(topLevel.encodedBytes);

  if (n == 0) {
    return dataBase64;
  } else {
    return "-----BEGIN RSA PUBLIC KEY-----\n$dataBase64\n-----END RSA PUBLIC KEY-----";
  }
}

// RSAPrivateKey to a String
String encodePrivateKeyToPem(RSAPrivateKey privateKey, int n) {
  var topLevel = ASN1Sequence();

  topLevel.add(ASN1Integer(privateKey.modulus!));
  topLevel.add(ASN1Integer(privateKey.exponent!));

  var dataBase64 = base64.encode(topLevel.encodedBytes);

  if (n == 0) {
    return dataBase64;
  } else {
    return "-----BEGIN PRIVATE KEY-----\n$dataBase64\n-----END PRIVATE KEY-----";
  }
}

// generate a random secureRandom variable
SecureRandom getSecureRandom() {
  var secureRandom = FortunaRandom();
  var random = Random.secure();
  List<int> seeds = [];
  for (int i = 0; i < 32; i++) {
    seeds.add(random.nextInt(255));
  }
  secureRandom.seed(KeyParameter(Uint8List.fromList(seeds)));
  return secureRandom;
}

// .....
// Generate RSA key pair
AsymmetricKeyPair<PublicKey, PrivateKey> computeRSAKeyPair(
    SecureRandom secureRandom) {
  var rsapars = RSAKeyGeneratorParameters(BigInt.from(65537), 4096, 5);
  var params = ParametersWithRandom(rsapars, secureRandom);
  var keyGenerator = RSAKeyGenerator();
  keyGenerator.init(params);
  return keyGenerator.generateKeyPair();
}

// .....
// encrypt the message with RSA algo
encrypt.Encrypted encryptM(encrypt.Encrypter encrypter, String message) {
  var result = encrypter.encrypt(message);
  return result;
}

// decrypt with RSA algo
String decryptM(encrypt.Encrypter encrypter, String message) {
  var result = encrypter.decrypt(encrypt.Encrypted.fromBase64(message));
  return result;
}

// update the serverRSPUBKey variable with the latest from Server
void watchKeys() async {
  serverRSPUBKey = parsePublicKey(
    await getServerPUBKey().then((result) => result.toString()),
  ); // Server public key

  serverEncodedPUBKey = encodePublicKeyToPem(serverRSPUBKey!, 1);
}

// String to RSAPublicKey
RSAPublicKey parsePublicKey(String pem) {
  final bytes = decodePEM(pem);
  final asn1Parser = ASN1Parser(bytes);
  final topLevelSeq = asn1Parser.nextObject() as ASN1Sequence;

  // The public key is wrapped inside another sequence
  final publicKeyBitString = topLevelSeq.elements[1] as ASN1BitString;
  final publicKeyAsn1Parser = ASN1Parser(publicKeyBitString.contentBytes());
  final publicKeySeq = publicKeyAsn1Parser.nextObject() as ASN1Sequence;

  final modulus = publicKeySeq.elements[0] as ASN1Integer;
  final exponent = publicKeySeq.elements[1] as ASN1Integer;

  return RSAPublicKey(
    modulus.valueAsBigInteger,
    exponent.valueAsBigInteger,
  );
}

// decode pem to a String
Uint8List decodePEM(String pem) {
  final startsWith = [
    '-----BEGIN RSA PRIVATE KEY-----',
    '-----BEGIN RSA PUBLIC KEY-----',
    '-----BEGIN PRIVATE KEY-----',
    '-----BEGIN PUBLIC KEY-----'
  ];

  final endsWith = [
    '-----END RSA PRIVATE KEY-----',
    '-----END RSA PUBLIC KEY-----',
    '-----END PRIVATE KEY-----',
    '-----END PUBLIC KEY-----'
  ];

  pem = pem.trim();
  for (final s in startsWith) {
    if (pem.startsWith(s)) {
      pem = pem.substring(s.length);
    }
  }
  for (final s in endsWith) {
    if (pem.endsWith(s)) {
      pem = pem.substring(0, pem.length - s.length);
    }
  }
  pem = pem.replaceAll('\n', '').replaceAll('\r', '');
  return base64.decode(pem);
}
