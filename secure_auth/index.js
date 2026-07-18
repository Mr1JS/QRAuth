const express = require('express');
const helmet = require('helmet');
const bodyParser = require('body-parser');
const dotenv = require('dotenv');
const authRoutes = require('./routes/auth');
const path = require('path');
dotenv.config();

const app = express();
// app.use(helmet({hsts: false}));
app.use(bodyParser.json());
app.use('/api', authRoutes);

app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));
app.use('/api/scripts', express.static(path.join(__dirname, 'public/scripts')));

const PORT = process.env.PORT || 3001;
app.listen(PORT);

process.on('SIGINT', () => {
    console.log('Server shutting down...');
});


module.exports = app;