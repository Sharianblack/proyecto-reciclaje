const pool = require('../config/db');
const { crearQR } = require('../utils/generar_qr');
const { calcularPuntosReciclaje } = require('../utils/puntos');

function esTextoValido(valor) {
  if (typeof valor !== 'string') return false;
  const limpio = valor.trim();
  return limpio.length > 0 && !/^\d+$/.test(limpio);
}

function esNumeroPositivoValido(valor, max = 500) {
  if (valor === null || valor === undefined || valor === '') return false;
  const num = Number(valor);
  return Number.isFinite(num) && num > 0 && num <= max;
}

const registrarReciclaje = async (req, res) => {
  const {
    id_ciudadano,
    email_ciudadano,
    id_acopio,
    tipo_material,
    peso_kg,
    codigo_qr
  } = req.body;

  if (!esTextoValido(tipo_material) || !esNumeroPositivoValido(peso_kg, 500)) {
    return res.status(400).json({
      error: 'Ingresa un material válido y un peso numérico mayor a 0 hasta 500 kg'
    });
  }

  const peso = Number(peso_kg);
  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    const actorId = req.body.id_operador || req.body.id_ciudadano;
    const actorRes = await client.query(
      'SELECT id_ciudadano, nombre, rol FROM ciudadanos WHERE id_ciudadano = $1',
      [actorId]
    );

    if (actorRes.rows.length === 0 || actorRes.rows[0].rol !== 'ACOPIO') {
      await client.query('ROLLBACK');
      return res.status(403).json({
        error: 'Solo un Centro de Acopio autorizado puede registrar entregas'
      });
    }

    let ciudadanoRes;
    if (email_ciudadano && String(email_ciudadano).trim().length > 0) {
      ciudadanoRes = await client.query(
        `SELECT id_ciudadano, nombre, email, eco_puntos_acumulados
         FROM ciudadanos
         WHERE LOWER(email) = LOWER($1)`,
        [String(email_ciudadano).trim()]
      );
    } else if (id_ciudadano) {
      ciudadanoRes = await client.query(
        `SELECT id_ciudadano, nombre, email, eco_puntos_acumulados
         FROM ciudadanos
         WHERE id_ciudadano = $1`,
        [id_ciudadano]
      );
    } else {
      await client.query('ROLLBACK');
      return res.status(400).json({
        error: 'Indica el correo o ID del ciudadano'
      });
    }

    if (ciudadanoRes.rows.length === 0) {
      await client.query('ROLLBACK');
      return res.status(404).json({
        error: 'Ciudadano no encontrado'
      });
    }

    const ciudadano = ciudadanoRes.rows[0];
    const puntosCalculados = calcularPuntosReciclaje(tipo_material, peso);
    const acopioId = id_acopio || 1;
    const qrFinal = codigo_qr || `QR_ECO_${ciudadano.id_ciudadano}_${Date.now()}`;

    await client.query(
      `INSERT INTO entregas_reciclaje
       (id_ciudadano, id_acopio, tipo_material,
        peso_kg, puntos_ganados, codigo_qr_seguro)
       VALUES ($1, $2, $3, $4, $5, $6)`,
      [
        ciudadano.id_ciudadano,
        acopioId,
        String(tipo_material).trim(),
        peso,
        puntosCalculados,
        qrFinal
      ]
    );

    const updateRes = await client.query(
      `UPDATE ciudadanos
       SET eco_puntos_acumulados = eco_puntos_acumulados + $1
       WHERE id_ciudadano = $2
       RETURNING eco_puntos_acumulados`,
      [puntosCalculados, ciudadano.id_ciudadano]
    );

    await client.query('COMMIT');

    const hostIp = process.env.HOST_IP || '192.168.1.2';
    const port = process.env.PORT || 3000;
    const textoParaQR =
      `http://${hostIp}:${port}/recibo.html?codigo=${encodeURIComponent(qrFinal)}&puntos=${puntosCalculados}&material=${encodeURIComponent(tipo_material)}`;

    const imagenGenerada = await crearQR(textoParaQR);

    res.status(200).json({
      mensaje: `¡Entrega registrada para ${ciudadano.nombre}: +${puntosCalculados} Eco-Puntos!`,
      codigo_qr: qrFinal,
      puntos_ganados: puntosCalculados,
      nuevo_saldo: updateRes.rows[0].eco_puntos_acumulados,
      qr_imagen: imagenGenerada
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error('[RECICLAJE] Error en la base de datos:', error);
    res.status(500).json({
      error: 'Hubo un problema al registrar la transacción'
    });
  } finally {
    client.release();
  }
};

const verificarQr = async (req, res) => {
  const codigo = (req.params.codigo || '').trim();
  if (!/^[A-Za-z0-9_-]{3,80}$/.test(codigo)) {
    return res.status(400).json({
      valido: false,
      error: 'Ingresa un código QR válido (solo letras, números y guiones)'
    });
  }

  try {
    const resultado = await pool.query(
      `SELECT e.codigo_qr_seguro, e.tipo_material,
              e.peso_kg, e.puntos_ganados, e.fecha_entrega,
              c.nombre AS ciudadano,
              p.nombre_lugar AS punto_acopio
       FROM entregas_reciclaje e
       JOIN ciudadanos c ON e.id_ciudadano = c.id_ciudadano
       JOIN puntos_acopio p ON e.id_acopio = p.id_acopio
       WHERE e.codigo_qr_seguro = $1`,
      [codigo]
    );

    if (resultado.rows.length === 0) {
      return res.status(404).json({
        valido: false,
        error: 'Código QR de entrega no registrado'
      });
    }

    res.json({
      valido: true,
      entrega: resultado.rows[0]
    });
  } catch (error) {
    console.error('[VERIFICAR-QR] Error SQL:', error);
    res.status(500).json({
      error: 'Error al verificar el código QR'
    });
  }
};

module.exports = { registrarReciclaje, verificarQr };