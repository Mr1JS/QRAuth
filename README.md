# QRAuth

### Password Login + Mobile Device Authentication + QR Code Website Login

![Node.js](https://img.shields.io/badge/Backend-Node.js-green)
![Flutter](https://img.shields.io/badge/Mobile-Flutter-blue)
![Security](https://img.shields.io/badge/Security-RSA%20%2B%20AES-red)
![Authentication](https://img.shields.io/badge/Auth-JWT-orange)

# 📖 Overview

This project is a secure authentication system that combines a **Node.js backend**, a **Flutter mobile application**, and a **web-based QR login system**.

The idea behind this project is to allow users to authenticate on a website using their already trusted mobile device.

The system supports two authentication methods:

* Traditional username/password login
* QR Code based authentication through a mobile device

The user can open the website, scan the generated QR code with the mobile application, approve the login, and the website will automatically authenticate the user.

---

# 🎥 Demo

The demonstration shows the complete authentication workflow:

<video src="./demo.mov" controls></video>

### Website (left side)

* Login website
* Generated QR Code
* Waiting for mobile authentication

### Mobile Application (right side)

* User already authenticated
* QR scanner
* Manual UUID input option

After approving the login inside the mobile application, the website automatically receives the authentication token and logs the user in.

---

# ✨ Features

## 🌐 Website Login

* QR Code based login
* Automatic authentication after approval
* UUID based login sessions
* Login timeout handling
* Manual UUID authentication support
* Simple dashboard redirect after successful login

## 📱 Mobile Application

* User registration
* Username/password login
* Secure token storage
* QR Code scanner
* Manual UUID input
* Device-based authentication approval

## 🔒 Security Features

* RSA encrypted communication
* AES encrypted key exchange
* JWT authentication
* bcrypt password hashing
* Temporary UUID sessions
* Secure token handling

---

# System Architecture

```
                    Website
                       |
                       |
                       v
                Node.js Server
                       |
        --------------------------------
        |                              |
        v                              v
 Authentication System             User Database
        |
        |
        v
 Flutter Mobile Application
```

---

# QR Authentication Workflow

## 1. Website creates a login session

When opening:

```
http://localhost:3001/api/login
```

the server creates a unique UUID.

Example:

```
xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

The UUID is stored temporarily on the server.

---

## 2. QR Code generation

The UUID is converted into a QR Code.

The website displays:

```
QR Code
   |
   |
UUID
```

The browser now waits for mobile authentication.

---

## 3. Mobile device scans the QR Code

The Flutter application reads the UUID and sends:

```
UUID
+
Current User Authentication Token
```

to the backend.

---

## 4. Server verifies the request

The backend:

1. Checks if the UUID exists
2. Validates the user's JWT token
3. Creates a new website authentication token
4. Stores the token temporarily

---

## 5. Website receives authentication

The website continuously waits for:

```
/api/wait/:uuid
```

Once the token is available:

```
Login successful
```

The user is redirected to the dashboard.

---

# 🔐 Security Implementation

## RSA Encryption

Communication between the Flutter application and the Node.js server uses RSA encryption.

The system generates:

```
Flutter Device
       |
       |
       v

RSA Key Exchange

       |
       |

Node.js Server
```

All sensitive communication is encrypted before transmission.

---

## AES Encryption

AES is used during the initial communication phase.

Implemented:

```
AES-256-CBC
```

---

## JWT Authentication

After successful authentication, the server creates a JWT token.

Example payload:

```json
{
    "id": "user-id"
}
```

Token lifetime:

```
20 minutes
```

---

## Password Protection

Passwords are never stored directly.

The registration process uses:

```
Password
    |
    v
bcrypt Hash
    |
    v
Database
```

---

# 🛠 Technologies

## Backend

* Node.js
* Express.js
* JWT
* bcryptjs
* Crypto Module
* RSA Encryption
* AES Encryption
* QRCode Generator
* EJS Templates

## Mobile Application

* Flutter
* Dart
* mobile_scanner
* flutter_secure_storage
* pointycastle
* encrypt package

---

# Project Structure

```
Project
│
├── secure_auth (Node.js Server)
│
│   ├── controllers
│   │       └── authController.js
│   │
│   ├── routes
│   │       └── auth.js
│   │
│   ├── models
│   │       ├── db.json
│   │       ├── keys.json
│   │       └── private.key
│   │
│   ├── views
│   │       └── login.ejs
│   │
│   ├── public
│   │       └── scripts
|   │           └── script.js
│   │
│   └── index.js
│
│
└── auth_sec_app (Flutter Application)

    ├── lib
       ├── auth
       |      ├── en_de.dart
       |      ├── http_request.dart
       |      └── login_value_check.dart
       |
       |
       ├── screen
       |      ├── data_op.dart
       |      ├── data.dart
       |      ├── login_page.dart
       |      └── qr_scanner.dart
       |
       |
       └── main.dart
```

---

# Installation

## Backend Setup

Install dependencies:

```bash
npm install
```

Create an environment file:

```
.env
```

Example:

```env
PORT=3001

clientPass=YOUR_AES_KEY
iv=YOUR_IV
```

Start the server:

```bash
node server.js
```

Server:

```
http://localhost:3001
```

---

## Flutter Setup

Install packages:

```bash
flutter pub get
```

Run application:

```bash
flutter run
```

---

# Website Login

Open:

```
http://localhost:3001/api/login
```

The server will:

1. Generate a UUID
2. Create a QR Code
3. Wait for mobile approval
4. Authenticate the browser session


---

# API Overview

## Authentication

| Method | Endpoint          | Description               |
| ------ | ----------------- | ------------------------- |
| POST   | `/api/login`      | Login user                |
| POST   | `/api/register`   | Create account            |
| GET    | `/api/login`      | Generate website QR login |
| GET    | `/api/wait/:uuid` | Wait for authentication   |

## QR Authentication

| Method | Endpoint            | Description           |
| ------ | ------------------- | --------------------- |
| POST   | `/api/qr`           | Approve website login |
| POST   | `/api/generateUUID` | Create UUID session   |

## User Data

| Method | Endpoint          | Description      |
| ------ | ----------------- | ---------------- |
| POST   | `/api/getData`    | Get user data    |
| PUT    | `/api/update`     | Update user data |
| DELETE | `/api/deleteData` | Delete account   |


---

# Developer Notes

This project demonstrates practical concepts in:

* Secure authentication
* Cryptography
* RSA/AES communication
* Mobile-device authentication
* QR-based login systems
* Backend and mobile integration


# 📜 License

This project is licensed under the MIT License.

You are free to use, modify, distribute, and use this project for personal or commercial purposes, provided that the original copyright notice and license are included.

See the [LICENSE](LICENSE) file for more information.