const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const fs = require('fs');
const crypto = require('crypto');
require('dotenv').config(); // load the evn file
// read files ..
let db = JSON.parse(fs.readFileSync('./models/db.json')) ?? [];
let keysDB = fs.readFileSync('./models/keys.json')
let keys = keysDB.length > 0 ? JSON.parse(keysDB) : { "keys": [] };
let privateKey = fs.readFileSync('./models/private.key');
//
// for the Server
let serverPRKey = null;
let serverPUBKey = null;
// from Client the Key
let clientPUBKey = null;
let clientresult;
const key = Buffer.from(process.env.clientPass, 'utf8');
const iv = Buffer.from(process.env.iv, 'utf8');
//UUID
let uuid = null;
let userSessions = [];
//unique counter
let counter = 0;

// encrypt the message
function encrypt(PUBkey, message) {

  let encryptedMessage = crypto.publicEncrypt({
    key: PUBkey
  }, Buffer.from(message));

  return encryptedMessage.toString('base64');

}

// decrypt the message
function decrypt(PRkey, encrypted) {

  let decryptedMessage = crypto.privateDecrypt({
    key: PRkey
  }, Buffer.from(encrypted, 'base64'));

  return decryptedMessage;

}

// generates the public and privatekey
function generateKey() {

  const { publicKey, privateKey } = crypto.generateKeyPairSync('rsa', {
    modulusLength: 2068
  });

  // privateKey for the server
  let privateKeyftmat = privateKey.export({
    format: 'pem',
    type: 'pkcs1',
    padding: crypto.constants.RSA_PKCS1_OAEP_PADDING
  });

  // publicKey for the server
  let publicKeyftmat = publicKey.export({
    type: 'spki',
    format: 'pem',
    padding: crypto.constants.RSA_PKCS1_OAEP_PADDING
  });

  // initialise the new private and public Key
  serverPRKey = privateKeyftmat;

  serverPUBKey = publicKeyftmat;

  // add the key in my keys file
  keys.keys.push({
    "privateKey": privateKeyftmat.replaceAll('\n', '\\n'),
    "publicKey": publicKeyftmat.replaceAll('\n', '\\n')
  });

  fs.writeFileSync('./models/keys.json', JSON.stringify(keys));

}

// test if the client has a valid serverPUBKey
function checkClientKey(clientPUBKey) {

  // replace \n with \\n to check if the key is available
  var clientFRKey = clientPUBKey.replaceAll('\n', '\\n');

  var result = keys.keys.find(serverKey => (serverKey.publicKey == clientFRKey));

  return result;

}

// turn the clientPUBKey in a RSA Object
function makeClientPUBkey(publicKeyBuffer) {

  return crypto.createPublicKey({
    key: Buffer.from(publicKeyBuffer, 'base64'),
    format: 'der',
    type: 'pkcs1'
  });
}


// encrypt in AES algo
function encryptAES(encryptedMessage) {

  const cipher = crypto.createCipheriv('aes-256-cbc', key, iv);
  let encrypted = cipher.update(encryptedMessage, 'utf8', 'base64');
  encrypted += cipher.final('base64');

  return encrypted;

}

// decrypt in AES Algo
function decryptAES(encryptedMessage) {

  const encryptedBase64 = encryptedMessage;

  const encryptedBuffer = Buffer.from(encryptedBase64, 'base64');

  const decipher = crypto.createDecipheriv('aes-256-cbc', key, iv);
  let decrypted = decipher.update(encryptedBuffer, 'base64', 'utf8');
  decrypted += decipher.final('utf8');

  return decrypted;

}

// create ID like #XX-XXXXXX-XXX_
function createID(clientUser) {

  let now = new Date();

  // range from 1 ... 15
  let extra = (counter % 15) + 1;

  //---

  // CALCULATE - the unique ID for each user

  let sum = now.getFullYear() + (now.getMonth() + 1);

  sum += now.getSeconds() + now.getMinutes() + now.getDate() + extra;

  sum *= now.getHours();

  //---

  let user = clientUser.substring(0, clientUser.indexOf('@'));

  let id = '#-';

  // fill id with unique number #-XXX-...

  user.split('').forEach((name, index) => {

    id = id + Math.trunc((name.charCodeAt() - 32) * 2 + 75);

    // done
    if (index == user.length - 1) {

      id += '-' + sum;

      console.log(id);

      return;

    }

    // if not done
    if (index % 2 == 0) {

      id = id + '-';
    }

  });

  console.log('done from here')

  counter++;

  return id;
}

// generate a new Token
function generateToken(data) {
  return jwt.sign({

    id: data

  }, privateKey, {

    expiresIn: "20min"

  });
}

// adds the Token next to the uuid (in userSes)
// 0 --> updates the DB with the data
// 1 --> updates the userSessions with the new data
function addToDB(index, itemSearch, data) {
  if (index == 0) {
    db.reduce((acc, item) => {

      if (item.id === itemSearch) {
        console.log(item.id);
        acc.push(Object.assign(item.data, data));
      }
      return acc;
    }, []);
  } else {
    userSessions.reduce((acc, item) => {
      if (item.uuid === itemSearch) {
        acc.push(Object.assign(item, data));
      }
      return acc;
    }, []);

  }
}

// delete the uuid and the token after response for privacy
function deleteToken(uuid) {

  let index = userSessions.indexOf(data => data.uuid === uuid);

  userSessions.splice(index, 1);

  console.log(userSessions);
}

// QR device waits for the token
function waitForToken(uuid) {
  return new Promise((resolve) => {
    let counter = -1;
    function checkArray() {
      counter++;
      let result = userSessions.find(data => data.uuid === uuid && data.token != 'undefined' && data.token != null);
      if (counter == 2) {
        resolve('timeout');
      } else if (result) {
        resolve(result.token);
      } else {
        console.log("123...");
        setTimeout(checkArray, 10000);
      }
    }
    checkArray();
  });
}



// check if the clientPUBKey exists
exports.checkKey = (req, res) => {

  // Decrypt the AES message and parse it as JSON Object
  let clientDecrypt = JSON.parse(decryptAES(req.body.message));

  // check if the serverPUBKey is valid
  let searchForKey = checkClientKey(clientDecrypt.s);

  // serverPUBKey is not valid :
  if (typeof searchForKey == 'undefined' || searchForKey == "") {

    // generate a new key pair
    generateKey();

    // covert the clientPUBKey in a RSA object and initialise it
    clientPUBKey = makeClientPUBkey(clientDecrypt.c);

    console.log('we are here ' + clientDecrypt.c);
    // the return message to the client
    clientresult = encryptAES(encrypt(clientPUBKey, serverPUBKey));

    res.status(200).send(clientresult);

    console.log('we are done');

    // if the serverPUBKey is valid:
  } else {

    serverPUBKey = searchForKey.publicKey.replaceAll('\\n', '\n');

    serverPRKey = searchForKey.privateKey.replaceAll('\\n', '\n');

    clientPUBKey = makeClientPUBkey(clientDecrypt.c);

    // message to the client
    clientresult = encryptAES(encrypt(clientPUBKey, "sV"));

    res.status(200).send(clientresult);

  }

}

// LogIn and create a new Token
exports.login = (req, res) => {

  // decrypt the RSA message then parse it as JSON
  let clientData = JSON.parse(decrypt(serverPRKey, req.body.message));


  console.log(clientData);
  try {

    // search for user in the DB
    let user = db.find(db => clientData.u == db.user);

    console.log(user);

    // user is not found: 
    if (typeof user == 'undefined' || user == null) {

      console.log('we do not found');

      // send for registration
      clientresult = encrypt(clientPUBKey, '!up');

      res.status(422).send(clientresult);

      // user exists:
    } else {

      // compare the password and check if it is correct
      let passCheck = bcrypt.compareSync(clientData.p, user.pass);

      // password does not match:
      if (passCheck == false) {

        // response to the client
        clientresult = encrypt(clientPUBKey, '!up');

        res.status(422).send(clientresult);

        // password is correct:
      } else {

        // genearte a new token
        let token = generateToken(user.id);

        console.log((jwt.verify(token, privateKey)).id);

        // response to the client
        clientresult = encrypt(clientPUBKey, token);

        res.status(200).send(clientresult);

      }
    }
  } catch (err) {
    // error
    // response to the client
    clientresult = encrypt(clientPUBKey, err.message);

    res.status(500).send(clientresult);

  }

}


// register for a new account
exports.register = (req, res) => {

  // decrypt the RSA message then parse it as JSON
  let clientData = JSON.parse(decrypt(serverPRKey, req.body.message));

  try {

    // check if the user is already in the DB
    let userData = db.find(userData => (userData.user == clientData.u));

    // user exists:
    if (userData != null) {

      // response to the client
      clientresult = encrypt(clientPUBKey, "uE"); // user is already in db

      res.status(200).send(clientresult);

    } else {

      // create a new user with id, username and password
      console.log('mydata : ' + clientData.data || {});

      // create a new id
      let id = createID(clientData.u);

      console.log('mydata : ' + id);

      // push it to the DB
      db.push({ id: id, user: clientData.u, pass: clientData.p, data: clientData.data || {} });

      fs.writeFile('./models/db.json', JSON.stringify(db), (err) => {
        if (err) console.log(err)
      });

      // generate and a new Token and log in
      let token = generateToken(id);

      // response to the client
      clientresult = encrypt(clientPUBKey, token);

      res.status(201).send(clientresult);

    }

  } catch (err) {
    // for errors

    clientresult = encrypt(clientPUBKey, (".." + err.message));

    res.status(500).send(clientresult);

  }
}


// generate a new UUID and waits for the token
exports.generateUUID = async (req, res) => {

  let clientData = JSON.parse(decrypt(serverPRKey, req.body.message));

  // the uuid is not valid or the DEVICE 1 hasn't any
  if (typeof clientData.uuid == 'undefined' || clientData.uuid == null) {

    // generate a new uuid
    uuid = crypto.randomUUID();

    // add the new uuid into the list
    userSessions.push({
      uuid: uuid
    });

    console.log(userSessions);

    // response
    clientresult = encrypt(clientPUBKey, uuid);

    // resposne for DEVICE 1
    res.status(200).json({ u: clientresult });

    // DEVICE 1 has a valid uuid
  } else {

    // wait for DEVICE 2 to scan it and create a new token
    const result = await waitForToken(clientData.uuid);

    // response
    clientresult = encrypt(clientPUBKey, result);

    // send the token to the DEVICE 1
    res.json({ g: clientresult });

    // delete the token from list after send
    deleteToken(clientData.uuid);

  }
}

// scan QR to log In
exports.qr = (req, res) => {

  let clientDataBody = JSON.parse(decrypt(serverPRKey, req.body.message));

  let checkUUID = userSessions.find(data => data.uuid == req.query.uuid);

  try {

    if (typeof checkUUID == 'undefined' || checkUUID == null) {

      clientresult = encrypt(clientPUBKey, 'UUID not found');

      res.status(200).send(clientresult);
    } else {
      // check if the user JWT is valid
      let verifyClientToken = jwt.verify(clientDataBody.token, privateKey);

      console.log('we have ' + verifyClientToken.id);

      // generate a new Token
      let newtoken = generateToken(verifyClientToken.id);

      // add the new token next to the uuid
      addToDB(1, checkUUID.uuid, {
        token: newtoken
      });

      console.log(userSessions);

      clientresult = encrypt(clientPUBKey, 'tS');

      // DEVICE 2 gets the success response
      res.send(clientresult);
    }
    // for errors
  } catch (error) {

    clientresult = encrypt(clientPUBKey, ('..' + error.message));

    res.send(clientresult);
  }

}




// get, update and delete data
// GET -- retuns data to the client
exports.getData = (req, res) => {

  // encrypt the message and save it as JSON object
  let clientData = JSON.parse(decrypt(serverPRKey, req.body.message));

  try {

    // check wether the jwt token is valid
    let verify = jwt.verify(clientData.token, privateKey);

    // search for data the id 
    let data = db.find(data => data.id === verify.id);

    // encrypt the data that was found
    clientresult = encrypt(clientPUBKey, JSON.stringify(data));

    res.send(clientresult);

  } catch (error) {
    // error

    clientresult = encrypt(clientPUBKey, '..' + error.message);

    res.send(clientresult);
  }
}

// UPDATE -- updates the data
exports.updateData = (req, res) => {

  // encrypt the message and save it as JSON object
  let clientData = JSON.parse(decrypt(serverPRKey, req.body.message));

  try {

    // calls the addToDB func to save the data to db
    addToDB(0, clientData.id, clientData.data);

    // DATA successfully saved
    clientresult = encrypt(clientPUBKey, 'uK');

    console.log(db);

    res.send(clientresult);

  } catch (error) {

    // error

    clientresult = encrypt(clientPUBKey, '..' + error.message);

    res.send(clientresult);

  }

}

// DELETE -- deletes the Data
exports.deleteData = (req, res) => {

  // encrypt the message and save it as JSON object
  let clientData = JSON.parse(decrypt(serverPRKey, req.body.message));

  try {

    // check for token validity
    let verify = jwt.verify(clientData.token, privateKey);

    console.log(verify.id);

    // find the index of id
    let index = db.findIndex(user => user.id === verify.id);

    // -1 --> user not found return uD
    if (index == -1) {

      clientresult = encrypt(clientPUBKey, 'aD');

      console.log(db);

    } else {

      // User found slice it from db
      db.splice(index, 1);

      console.log(db);

      clientresult = encrypt(clientPUBKey, db);

    }

    res.send(clientresult);

  } catch (error) {

    // error
    clientresult = encrypt(clientPUBKey, '..' + error.message);


    res.send(clientresult);

  }

}


// WEB LOGIN QR CODE
exports.webLogin = async (req, res) => {

  // create UUID
  const newUUID = crypto.randomUUID();

  // save UUID for QR login
  userSessions.push({
    uuid: newUUID,
  });


  console.log(userSessions);


  // create QR image
  const QRCode = require('qrcode');

  let qrImage = await QRCode.toDataURL(newUUID);


  // show website
  res.render('login', {
    uuid: newUUID,
    qr: qrImage
  });

};

exports.waitWebLogin = async (req, res) => {

  console.log("Waiting for UUID:", req.params.uuid);

  const token = await waitForToken(req.params.uuid);

  if (token === "timeout") {

    return res.json({
      success: false
    });

  }

  deleteToken(req.params.uuid);

  res.json({
    success: true,
    token: token
  });

};