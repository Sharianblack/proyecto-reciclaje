const express = require('express');
const router = express.Router();
const {
  consultarCiudadano,
  listarRecompensas,
  canjearRecompensa,
  validarCupon,
  obtenerHistorial
} = require('../controllers/recompensas.controller');

router.get('/ciudadano/:id', consultarCiudadano);
router.get('/recompensas', listarRecompensas);
router.post('/canjear', canjearRecompensa);
router.post('/validar-cupon', validarCupon);
router.get('/historial/:id', obtenerHistorial);

module.exports = router;