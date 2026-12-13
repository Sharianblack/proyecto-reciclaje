const express = require('express');
const router = express.Router();
const {
  registrar,
  verificarCorreo,
  reenviarCodigo,
  solicitarRecuperacion,
  restablecerPassword,
  login,
} = require('../controllers/auth.controller');

router.post('/registro', registrar);
router.post('/verificar-correo', verificarCorreo);
router.post('/reenviar-codigo', reenviarCodigo);
router.post('/solicitar-recuperacion', solicitarRecuperacion);
router.post('/restablecer-password', restablecerPassword);
router.post('/login', login);

module.exports = router;