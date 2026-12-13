const express = require('express');
const router = express.Router();
const { registrarReciclaje, verificarQr } = require('../controllers/reciclaje.controller');

router.post('/registrar-reciclaje', registrarReciclaje);
router.get('/verificar-qr', verificarQr);
router.get('/verificar-qr/:codigo', verificarQr);

module.exports = router;