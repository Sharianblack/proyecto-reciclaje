const bcrypt = require('bcrypt');
const pool = require('../config/db');

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const NOMBRE_REGEX = /^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ' -]{2,80}$/;

function esCorreoValido(email) {
  if (typeof email !== 'string') return false;
  return EMAIL_REGEX.test(email.trim().toLowerCase());
}

function esNombreValido(nombre) {
  if (typeof nombre !== 'string') return false;
  const limpio = nombre.trim();
  return NOMBRE_REGEX.test(limpio) && !/^\d+$/.test(limpio);
}

const registrar = async (req, res) => {
  const { nombre, email, password } = req.body;
  console.log('[REGISTRO] Intento de registro:', { nombre, email });

  if (!nombre || !email || !password) {
    console.warn('[REGISTRO] Faltan campos obligatorios');
    return res.status(400).json({
      error: 'Completa nombre, correo y contraseña'
    });
  }

  if (!esNombreValido(nombre)) {
    return res.status(400).json({
      error: 'El nombre solo debe contener letras y espacios (mínimo 2 caracteres)'
    });
  }

  if (!esCorreoValido(email)) {
    return res.status(400).json({
      error: 'Ingresa un correo electrónico válido (ejemplo: usuario@dominio.com)'
    });
  }

  if (typeof password !== 'string' || password.trim().length < 4) {
    return res.status(400).json({
      error: 'La contraseña debe tener al menos 4 caracteres'
    });
  }

  try {
    const correo = email.trim().toLowerCase();
    const nombreLimpio = nombre.trim().replace(/\s+/g, ' ');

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
      [nombreLimpio, correo, passwordHash]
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
};

const login = async (req, res) => {
  const { email, password } = req.body;
  console.log('[LOGIN] Intento de login para:', email);

  if (!email || !password) {
    console.warn('[LOGIN] Correo o contraseña vacíos');
    return res.status(400).json({
      error: 'Ingresa tu correo y contraseña'
    });
  }

  if (!esCorreoValido(email)) {
    return res.status(400).json({
      error: 'Ingresa un correo electrónico válido (ejemplo: usuario@dominio.com)'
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
};

module.exports = { registrar, login };