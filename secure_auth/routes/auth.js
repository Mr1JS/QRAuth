// user test0 - test3 --> password: HelloW2, test4 : test1234

const { register, login, check, checkKey, generateUUID, qr, updateData, getData, deleteData, webLogin, waitWebLogin} = require('../controllers/authController');
const router = require('express').Router();

// Website QR Login
router.get('/login', webLogin);
router.get('/wait/:uuid', waitWebLogin);
router.get("/dashboard",(req,res)=>{
    res.send("<h1>Login successful </h1>");
});

// check the key
router.post('/', checkKey);

// login and register a User
router.post('/login', login);
router.post('/register', register);

// connect DEVICES throught QR-Code
router.post('/qr:uuid', qr);
router.post('/qr', qr);
router.post('/generateUUID', generateUUID);

// get, update and delete data
router.put('/update', updateData);
router.post('/getData', getData);
router.delete('/deleteData', deleteData);

module.exports = router;