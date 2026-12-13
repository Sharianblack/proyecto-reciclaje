const pool = require('../config/db');
const { crearQR } = require('../utils/generar_qr');

const consultarCiudadano = async (req, res) => {
  try {
    const resultado = await pool.query(
      `SELECT id_ciudadano, nombre, email,
              eco_puntos_acumulados, rol
       FROM ciudadanos
       WHERE id_ciudadano = $1`,
      [req.params.id]
    );

    if (resultado.rows.length === 0) {
      console.warn('[CIUDADANO] No encontrado ID:', req.params.id);
      return res.status(404).json({
        error: 'Ciudadano no encontrado'
      });
    }

    res.json(resultado.rows[0]);
  } catch (error) {
    console.error('[CIUDADANO] Error SQL:', error);
    res.status(500).json({
      error: 'Error al consultar el saldo'
    });
  }
};

const listarRecompensas = async (req, res) => {
  try {
    const resultado = await pool.query(
      'SELECT * FROM negocios_locales ORDER BY costo_en_puntos ASC'
    );

    res.json(resultado.rows);
  } catch (error) {
    console.error('[RECOMPENSAS] Error SQL:', error);
    res.status(500).json({
      error: 'Error al cargar recompensas'
    });
  }
};

const canjearRecompensa = async (req, res) => {
  const { id_ciudadano, id_negocio } = req.body;

  const idCiudadanoNum = Number(id_ciudadano);
  const idNegocioNum = Number(id_negocio);

  if (
    !Number.isInteger(idCiudadanoNum) ||
    idCiudadanoNum <= 0 ||
    !Number.isInteger(idNegocioNum) ||
    idNegocioNum <= 0
  ) {
    return res.status(400).json({
      error: 'Datos de canje inválidos'
    });
  }

  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    const userRes = await client.query(
      `SELECT eco_puntos_acumulados
       FROM ciudadanos
       WHERE id_ciudadano = $1
       FOR UPDATE`,
      [idCiudadanoNum]
    );

    const premioRes = await client.query(
      'SELECT * FROM negocios_locales WHERE id_negocio = $1',
      [idNegocioNum]
    );

    if (userRes.rows.length === 0 || premioRes.rows.length === 0) {
      await client.query('ROLLBACK');
      console.warn('[CANJE] Usuario o premio inválido:', { id_ciudadano, id_negocio });
      return res.status(404).json({
        error: 'Usuario o premio no válido'
      });
    }

    const puntosActuales = Number(userRes.rows[0].eco_puntos_acumulados);
    const premio = premioRes.rows[0];

    if (puntosActuales < Number(premio.costo_en_puntos)) {
      await client.query('ROLLBACK');
      console.warn('[CANJE] Saldo insuficiente:', { puntosActuales, costo: premio.costo_en_puntos });
      return res.status(400).json({
        error: 'No tienes suficientes Eco-Puntos para este premio'
      });
    }

    const codigoCupon = `CUPON-${idCiudadanoNum}-${Date.now()}`;
    const qrCupon = await crearQR(codigoCupon);

    await client.query(
      `UPDATE ciudadanos
       SET eco_puntos_acumulados = eco_puntos_acumulados - $1
       WHERE id_ciudadano = $2`,
      [premio.costo_en_puntos, idCiudadanoNum]
    );

    await client.query(
      `INSERT INTO canjes_recompensas
       (id_ciudadano, id_negocio, puntos_gastados, codigo_cupon)
       VALUES ($1, $2, $3, $4)`,
      [
         idCiudadanoNum,
        idNegocioNum,
        premio.costo_en_puntos,
        codigoCupon
      ]
    );

    await client.query('COMMIT');

    res.status(200).json({
      mensaje: `¡Canjeaste "${premio.recompensa_ofrecida}" con éxito!`,
      nuevo_saldo: puntosActuales - Number(premio.costo_en_puntos),
      codigo_cupon: codigoCupon,
      qr_cupon: qrCupon
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error('[CANJE] Error en la base de datos:', error);
    res.status(500).json({
      error: 'Hubo un problema al procesar el canje'
    });
  } finally {
    client.release();
  }
};

const validarCupon = async (req, res) => {
  const { codigo_cupon } = req.body;

  if (typeof codigo_cupon !== 'string' || !/^[A-Za-z0-9_-]{3,80}$/.test(codigo_cupon.trim())) {
    return res.status(400).json({
      valido: false,
      error: 'Ingresa un código de cupón válido (solo letras, números y guiones)'
    });
  }

  const codigoLimpio = codigo_cupon.trim();
  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    const cuponRes = await client.query(
      `SELECT cr.id_canje, cr.estado,
              cr.puntos_gastados,
              nl.recompensa_ofrecida,
              nl.nombre_negocio,
              c.nombre AS ciudadano
       FROM canjes_recompensas cr
       JOIN negocios_locales nl ON cr.id_negocio = nl.id_negocio
       JOIN ciudadanos c ON cr.id_ciudadano = c.id_ciudadano
       WHERE cr.codigo_cupon = $1
       FOR UPDATE`,
      [codigoLimpio]
    );

    if (cuponRes.rows.length === 0) {
      await client.query('ROLLBACK');
      return res.status(404).json({
        valido: false,
        error: 'Cupón inexistente o inválido'
      });
    }

    const cupon = cuponRes.rows[0];

    if (cupon.estado === 'USADO') {
      await client.query('ROLLBACK');
      return res.status(400).json({
        valido: false,
        error: 'Este cupón ya fue utilizado anteriormente'
      });
    }

    await client.query(
      `UPDATE canjes_recompensas
       SET estado = 'USADO'
       WHERE id_canje = $1`,
      [cupon.id_canje]
    );

    await client.query('COMMIT');

    res.status(200).json({
      valido: true,
      mensaje: `Cupón válido y redimido para ${cupon.ciudadano}: ${cupon.recompensa_ofrecida} (${cupon.nombre_negocio})`
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error('[VALIDAR-CUPON] Error SQL:', error);
    res.status(500).json({
      error: 'Error al validar el cupón'
    });
  } finally {
    client.release();
  }
};

const obtenerHistorial = async (req, res) => {
  const idCiudadano = req.params.id;
  try {
    const entregasRes = await pool.query(
      `SELECT e.id_entrega,
              e.tipo_material,
              e.peso_kg,
              e.puntos_ganados,
              e.codigo_qr_seguro,
              e.fecha_entrega,
              p.nombre_lugar AS punto_acopio
       FROM entregas_reciclaje e
       LEFT JOIN puntos_acopio p ON e.id_acopio = p.id_acopio
       WHERE e.id_ciudadano = $1
       ORDER BY e.fecha_entrega DESC`,
      [idCiudadano]
    );

    const canjesRes = await pool.query(
      `SELECT cr.id_canje,
              cr.puntos_gastados,
              cr.codigo_cupon,
              cr.estado,
              cr.fecha_canje,
              nl.nombre_negocio,
              nl.recompensa_ofrecida
       FROM canjes_recompensas cr
       LEFT JOIN negocios_locales nl ON cr.id_negocio = nl.id_negocio
       WHERE cr.id_ciudadano = $1
       ORDER BY cr.fecha_canje DESC`,
      [idCiudadano]
    );

    res.json({
      entregas: entregasRes.rows,
      canjes: canjesRes.rows,
    });
  } catch (error) {
    console.error('[HISTORIAL] Error al cargar historial:', error);
    res.status(500).json({ error: 'Error al obtener el historial del ciudadano' });
  }
};

module.exports = {
  consultarCiudadano,
  listarRecompensas,
  canjearRecompensa,
  validarCupon,
  obtenerHistorial
};