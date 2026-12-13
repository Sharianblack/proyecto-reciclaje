const express = require('express');
const cors = require('cors');
const { Pool } = require('pg');
const { crearQR } = require('./generar_qr');
const bcrypt = require('bcrypt');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

const pool = new Pool({
  user: process.env.DB_USER || 'postgres',
  host: process.env.DB_HOST || 'localhost',
  database: process.env.DB_NAME || 'reciclaje_db',
  password: process.env.DB_PASSWORD,
  port: Number(process.env.DB_PORT) || 5432,
});

pool.connect()
  .then((client) => {
    console.log('¡Conectado a PostgreSQL con éxito!');
    client.release();
  })
  .catch((err) =>
    console.error('Error al conectar a la base de datos:', err.stack)
  );

app.use(cors());
app.use(express.json());
app.use(express.static('public'));

app.get('/', (req, res) => {
  res.send('Servidor de reciclaje activo');
});

// ==========================================
// CALCULAR ECO-PUNTOS EN EL SERVIDOR
// ==========================================
function calcularPuntosReciclaje(tipoMaterial, pesoKg) {
  const mat = (tipoMaterial || '').toLowerCase();
  let puntosPorKg = 20;

  if (
    mat.includes('pet') ||
    mat.includes('plástico') ||
    mat.includes('plastico')
  ) {
    puntosPorKg = 20;
  } else if (
    mat.includes('cartón') ||
    mat.includes('carton') ||
    mat.includes('papel')
  ) {
    puntosPorKg = 15;
  } else if (mat.includes('vidrio')) {
    puntosPorKg = 25;
  } else if (
    mat.includes('aluminio') ||
    mat.includes('metal') ||
    mat.includes('lata')
  ) {
    puntosPorKg = 35;
  }

  return Math.max(1, Math.round(pesoKg * puntosPorKg));
}

// ==========================================
// 1. REGISTRO DE NUEVO CIUDADANO
// ==========================================
app.post('/api/registro', async (req, res) => {
  const { nombre, email, password } = req.body;
  console.log('[REGISTRO] Intento de registro:', { nombre, email });

  if (!nombre || !email || !password) {
    console.warn('[REGISTRO] Faltan campos obligatorios');
    return res.status(400).json({
      error: 'Completa nombre, correo y contraseña'
    });
  }

  try {
    const correo = email.trim().toLowerCase();

    const existe = await pool.query(
      'SELECT id_ciudadano FROM ciudadanos WHERE LOWER(email) = $1',
      [correo]
    );

    if (existe.rows.length > 0) {
      console.warn('[REGISTRO] Correo ya existe:', correo);
      return res.status(409).json({
        error: 'Ese correo ya está registrado'
      });
    }

    const passwordHash = await bcrypt.hash(password, 12);

    const nuevo = await pool.query(
      `INSERT INTO ciudadanos
       (nombre, email, password, eco_puntos_acumulados, rol)
       VALUES ($1, $2, $3, 0, 'CIUDADANO')
       RETURNING id_ciudadano, nombre, email,
                 eco_puntos_acumulados, rol`,
      [nombre.trim(), correo, passwordHash]
    );

    console.log('[REGISTRO] Usuario creado:', nuevo.rows[0]);

    res.status(201).json({
      mensaje: 'Cuenta creada con éxito',
      usuario: nuevo.rows[0]
    });
  } catch (error) {
    console.error('[REGISTRO] Error SQL/Servidor:', error);
    res.status(500).json({
      error: 'Error al registrar usuario'
    });
  }
});

// ==========================================
// 2. INICIO DE SESIÓN
// ==========================================
app.post('/api/login', async (req, res) => {
  const { email, password } = req.body;
  console.log('[LOGIN] Intento de login para:', email);

  if (!email || !password) {
    console.warn('[LOGIN] Correo o contraseña vacíos');
    return res.status(400).json({
      error: 'Ingresa tu correo y contraseña'
    });
  }

  try {
    const correo = email.trim().toLowerCase();
    const resUser = await pool.query(
      `SELECT id_ciudadano, nombre, email,
              password, eco_puntos_acumulados, rol
       FROM ciudadanos
       WHERE LOWER(email) = $1`,
      [correo]
    );

    if (resUser.rows.length === 0) {
      console.warn('[LOGIN] No existe ningún usuario con email:', correo);
      return res.status(401).json({
        error: 'Correo o contraseña incorrectos'
      });
    }

    const usuario = resUser.rows[0];
    console.log('[LOGIN] Usuario encontrado:', {
      id: usuario.id_ciudadano,
      email: usuario.email,
      rol: usuario.rol,
      tieneHashBcrypt: typeof usuario.password === 'string' && usuario.password.startsWith('$2')
    });

    let passwordValida = false;
    if (typeof usuario.password === 'string' && usuario.password.startsWith('$2')) {
      passwordValida = await bcrypt.compare(password, usuario.password);
    } else {
      // Compatibilidad con registros antiguos insertados en texto plano en SQL
      passwordValida = usuario.password === password;
      if (passwordValida) {
        console.warn('[LOGIN] AVISO: Contraseña en texto plano para', usuario.email, '- considera hashearla con bcrypt');
      }
    }

    if (!passwordValida) {
      console.warn('[LOGIN] Contraseña incorrecta para:', correo);
      return res.status(401).json({
        error: 'Correo o contraseña incorrectos'
      });
    }

    delete usuario.password;
    usuario.rol = usuario.rol || 'CIUDADANO';

    console.log('[LOGIN] Acceso concedido:', usuario);

    res.json({
      mensaje: 'Sesión iniciada',
      usuario
    });
  } catch (error) {
    console.error('[LOGIN] Error SQL/Servidor:', error);
    res.status(500).json({
      error: 'Error al iniciar sesión'
    });
  }
});

// ==========================================
// 3. REGISTRAR ENTREGA DE MATERIAL RECICLABLE
// ==========================================
app.post('/api/registrar-reciclaje', async (req, res) => {
  const {
    id_ciudadano,
    email_ciudadano,
    id_acopio,
    tipo_material,
    peso_kg,
    codigo_qr
  } = req.body;

  console.log('[RECICLAJE] Payload recibido:', req.body);

  const peso = Number(peso_kg);
  if (!tipo_material || Number.isNaN(peso) || peso <= 0 || peso > 500) {
    console.warn('[RECICLAJE] Peso o material inválido:', { tipo_material, peso_kg });
    return res.status(400).json({
      error: 'Ingresa un material y un peso válido (entre 0.1 y 500 kg)'
    });
  }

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
      console.warn('[RECICLAJE] Acceso denegado. Rol no autorizado:', actorRes.rows[0]?.rol);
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
      console.warn('[RECICLAJE] Falta email_ciudadano o id_ciudadano');
      return res.status(400).json({
        error: 'Indica el correo o ID del ciudadano'
      });
    }

    if (ciudadanoRes.rows.length === 0) {
      await client.query('ROLLBACK');
      console.warn('[RECICLAJE] Ciudadano no encontrado:', { email_ciudadano, id_ciudadano });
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

    const textoParaQR =
      `http://192.168.1.2:3000/recibo.html?codigo=${encodeURIComponent(qrFinal)}&puntos=${puntosCalculados}&material=${encodeURIComponent(tipo_material)}`;

    const imagenGenerada = await crearQR(textoParaQR);

    console.log('[RECICLAJE] Entrega registrada:', {
      ciudadano: ciudadano.email,
      puntosCalculados,
      nuevoSaldo: updateRes.rows[0].eco_puntos_acumulados,
      qrFinal
    });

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
});

// ==========================================
// 4. CONSULTAR SALDO DEL CIUDADANO
// ==========================================
app.get('/api/ciudadano/:id', async (req, res) => {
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
});

// ==========================================
// 5. LISTAR RECOMPENSAS
// ==========================================
app.get('/api/recompensas', async (req, res) => {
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
});

// ==========================================
// 6. CANJEAR RECOMPENSA
// ==========================================
app.post('/api/canjear', async (req, res) => {
  const { id_ciudadano, id_negocio } = req.body;
  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    const userRes = await client.query(
      `SELECT eco_puntos_acumulados
       FROM ciudadanos
       WHERE id_ciudadano = $1
       FOR UPDATE`,
      [id_ciudadano]
    );

    const premioRes = await client.query(
      'SELECT * FROM negocios_locales WHERE id_negocio = $1',
      [id_negocio]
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

    const codigoCupon = `CUPON-${id_ciudadano}-${Date.now()}`;
    const qrCupon = await crearQR(codigoCupon);

    await client.query(
      `UPDATE ciudadanos
       SET eco_puntos_acumulados = eco_puntos_acumulados - $1
       WHERE id_ciudadano = $2`,
      [premio.costo_en_puntos, id_ciudadano]
    );

    await client.query(
      `INSERT INTO canjes_recompensas
       (id_ciudadano, id_negocio, puntos_gastados, codigo_cupon)
       VALUES ($1, $2, $3, $4)`,
      [
        id_ciudadano,
        id_negocio,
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
});

// ==========================================
// 7. VERIFICAR QR DE ENTREGA
// ==========================================
app.get('/api/verificar-qr/:codigo', async (req, res) => {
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
      [req.params.codigo]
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
});

// ==========================================
// 8. VALIDAR CUPÓN EN NEGOCIO LOCAL
// ==========================================
app.post('/api/validar-cupon', async (req, res) => {
  const { codigo_cupon } = req.body;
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
      [codigo_cupon]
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
});

// ==========================================
// 9. HISTORIAL DE ENTREGAS Y CANJES
// ==========================================
app.get('/api/historial/:id', async (req, res) => {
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
});

// ==========================================
// INICIAR SERVIDOR
// ==========================================
app.listen(PORT, () => {
  console.log(
    `Servidor de reciclaje corriendo en http://localhost:${PORT}`
  );
});