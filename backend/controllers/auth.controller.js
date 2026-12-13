const bcrypt = require('bcrypt');
const pool = require('../config/db');
const {
  generarCodigoSeisDigitos,
  enviarCodigoVerificacion,
  enviarCodigoRecuperacion,
} = require('../utils/mailer');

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

  if (!nombre || !email || !password) {
    return res.status(400).json({ error: 'Completa nombre, correo y contraseña' });
  }
  if (!esNombreValido(nombre)) {
    return res.status(400).json({ error: 'El nombre solo debe contener letras y espacios (mínimo 2 caracteres)' });
  }
  if (!esCorreoValido(email)) {
    return res.status(400).json({ error: 'Ingresa un correo electrónico válido' });
  }
  if (typeof password !== 'string' || password.trim().length < 4) {
    return res.status(400).json({ error: 'La contraseña debe tener al menos 4 caracteres' });
  }

  try {
    const correo = email.trim().toLowerCase();
    const nombreLimpio = nombre.trim().replace(/\s+/g, ' ');
    const codigo = generarCodigoSeisDigitos();
    const passwordHash = await bcrypt.hash(password, 12);

    const existe = await pool.query(
      'SELECT id_ciudadano, email_verificado FROM ciudadanos WHERE LOWER(email) = $1',
      [correo]
    );

    if (existe.rows.length > 0) {
      const registroPrevio = existe.rows[0];
      if (registroPrevio.email_verificado) {
        return res.status(409).json({ error: 'Ese correo ya está registrado' });
      }

      await pool.query(
        `UPDATE ciudadanos
         SET nombre = $1, password = $2, codigo_verificacion = $3,
             codigo_expira = NOW() + INTERVAL '15 minutes', intentos_verificacion = 0
         WHERE id_ciudadano = $4`,
        [nombreLimpio, passwordHash, codigo, registroPrevio.id_ciudadano]
      );

      await enviarCodigoVerificacion(correo, nombreLimpio, codigo);
      return res.status(200).json({
        mensaje: 'Te enviamos un nuevo código de verificación a tu correo',
        requiere_verificacion: true,
        email: correo,
      });
    }

    await pool.query(
      `INSERT INTO ciudadanos
       (nombre, email, password, eco_puntos_acumulados, rol, email_verificado, codigo_verificacion, codigo_expira, intentos_verificacion)
       VALUES ($1, $2, $3, 0, 'CIUDADANO', FALSE, $4, NOW() + INTERVAL '15 minutes', 0)`,
      [nombreLimpio, correo, passwordHash, codigo]
    );

    await enviarCodigoVerificacion(correo, nombreLimpio, codigo);

    return res.status(201).json({
      mensaje: 'Código de verificación enviado a tu correo',
      requiere_verificacion: true,
      email: correo,
    });
  } catch (error) {
    console.error('[REGISTRO] Error:', error);
    return res.status(500).json({ error: 'No se pudo completar el registro o enviar el correo' });
  }
};

const verificarCorreo = async (req, res) => {
  const { email, codigo } = req.body;

  if (!esCorreoValido(email)) {
    return res.status(400).json({ error: 'Correo electrónico inválido' });
  }
  const codigoLimpio = typeof codigo === 'string' ? codigo.trim() : '';
  if (!/^\d{6}$/.test(codigoLimpio)) {
    return res.status(400).json({ error: 'Ingresa el código numérico de 6 dígitos' });
  }

  try {
    const correo = email.trim().toLowerCase();
    const resUser = await pool.query(
      `SELECT id_ciudadano, nombre, email, eco_puntos_acumulados, rol,
              email_verificado, codigo_verificacion, intentos_verificacion,
              (codigo_expira IS NOT NULL AND codigo_expira > NOW()) AS vigente
       FROM ciudadanos WHERE LOWER(email) = $1`,
      [correo]
    );

    if (resUser.rows.length === 0) {
      return res.status(404).json({ error: 'No encontramos ninguna cuenta con ese correo' });
    }

    const usuario = resUser.rows[0];

    if (usuario.email_verificado) {
      return res.status(200).json({
        mensaje: 'Tu correo ya estaba verificado',
        usuario: {
          id_ciudadano: usuario.id_ciudadano,
          nombre: usuario.nombre,
          email: usuario.email,
          eco_puntos_acumulados: usuario.eco_puntos_acumulados,
          rol: usuario.rol || 'CIUDADANO',
        },
      });
    }

    if (!usuario.codigo_verificacion || usuario.intentos_verificacion >= 5) {
      return res.status(429).json({
        error: 'Demasiados intentos fallidos. Solicita un código nuevo',
      });
    }

    if (usuario.codigo_verificacion !== codigoLimpio) {
      const nuevosIntentos = (usuario.intentos_verificacion || 0) + 1;
      if (nuevosIntentos >= 5) {
        await pool.query(
          'UPDATE ciudadanos SET codigo_verificacion = NULL, intentos_verificacion = 5 WHERE id_ciudadano = $1',
          [usuario.id_ciudadano]
        );
        return res.status(429).json({
          error: 'Superaste los 5 intentos permitidos. Solicita un código nuevo',
        });
      }

      await pool.query(
        'UPDATE ciudadanos SET intentos_verificacion = $1 WHERE id_ciudadano = $2',
        [nuevosIntentos, usuario.id_ciudadano]
      );
      return res.status(400).json({
        error: `Código incorrecto. Te quedan ${5 - nuevosIntentos} intento(s)`,
      });
    }

    if (!usuario.vigente) {
      return res.status(400).json({ error: 'El código expiró. Solicita uno nuevo' });
    }

    const actualizado = await pool.query(
      `UPDATE ciudadanos
       SET email_verificado = TRUE, codigo_verificacion = NULL,
           codigo_expira = NULL, intentos_verificacion = 0
       WHERE id_ciudadano = $1
       RETURNING id_ciudadano, nombre, email, eco_puntos_acumulados, rol`,
      [usuario.id_ciudadano]
    );

    const userFinal = actualizado.rows[0];
    userFinal.rol = userFinal.rol || 'CIUDADANO';

    return res.status(200).json({
      mensaje: '¡Correo verificado con éxito!',
      usuario: userFinal,
    });
  } catch (error) {
    console.error('[VERIFICAR-CORREO] Error:', error);
    return res.status(500).json({ error: 'Error al verificar el código' });
  }
};

const reenviarCodigo = async (req, res) => {
  const { email } = req.body;
  if (!esCorreoValido(email)) {
    return res.status(400).json({ error: 'Ingresa un correo electrónico válido' });
  }

  try {
    const correo = email.trim().toLowerCase();
    const resUser = await pool.query(
      'SELECT id_ciudadano, nombre, email_verificado FROM ciudadanos WHERE LOWER(email) = $1',
      [correo]
    );

    if (resUser.rows.length === 0) {
      return res.status(404).json({ error: 'No existe una cuenta con ese correo' });
    }

    const usuario = resUser.rows[0];
    if (usuario.email_verificado) {
      return res.status(400).json({ error: 'Este correo ya está verificado. Puedes iniciar sesión' });
    }

    const nuevoCodigo = generarCodigoSeisDigitos();
    await pool.query(
      `UPDATE ciudadanos
       SET codigo_verificacion = $1, codigo_expira = NOW() + INTERVAL '15 minutes', intentos_verificacion = 0
       WHERE id_ciudadano = $2`,
      [nuevoCodigo, usuario.id_ciudadano]
    );

    await enviarCodigoVerificacion(correo, usuario.nombre, nuevoCodigo);
    return res.status(200).json({ mensaje: 'Te enviamos un nuevo código de 6 dígitos' });
  } catch (error) {
    console.error('[REENVIAR-CODIGO] Error:', error);
    return res.status(500).json({ error: 'No se pudo reenviar el código' });
  }
};

const solicitarRecuperacion = async (req, res) => {
  const { email } = req.body;
  if (!esCorreoValido(email)) {
    return res.status(400).json({ error: 'Ingresa un correo electrónico válido' });
  }

  try {
    const correo = email.trim().toLowerCase();
    const resUser = await pool.query(
      'SELECT id_ciudadano, nombre FROM ciudadanos WHERE LOWER(email) = $1',
      [correo]
    );

    if (resUser.rows.length === 0) {
      return res.status(404).json({ error: 'No existe una cuenta registrada con ese correo' });
    }

    const usuario = resUser.rows[0];
    const codigo = generarCodigoSeisDigitos();

    await pool.query(
      `UPDATE ciudadanos
       SET codigo_recuperacion = $1, recuperacion_expira = NOW() + INTERVAL '15 minutes'
       WHERE id_ciudadano = $2`,
      [codigo, usuario.id_ciudadano]
    );

    await enviarCodigoRecuperacion(correo, usuario.nombre, codigo);
    return res.status(200).json({
      mensaje: 'Te enviamos un código de 6 dígitos para restablecer tu contraseña',
    });
  } catch (error) {
    console.error('[SOLICITAR-RECUPERACION] Error:', error);
    return res.status(500).json({ error: 'No se pudo enviar el correo de recuperación' });
  }
};

const restablecerPassword = async (req, res) => {
  const { email, codigo, nuevaPassword } = req.body;

  if (!esCorreoValido(email)) {
    return res.status(400).json({ error: 'Correo electrónico inválido' });
  }
  const codigoLimpio = typeof codigo === 'string' ? codigo.trim() : '';
  if (!/^\d{6}$/.test(codigoLimpio)) {
    return res.status(400).json({ error: 'Ingresa el código de 6 dígitos enviado a tu correo' });
  }
  if (typeof nuevaPassword !== 'string' || nuevaPassword.trim().length < 4) {
    return res.status(400).json({ error: 'La nueva contraseña debe tener al menos 4 caracteres' });
  }

  try {
    const correo = email.trim().toLowerCase();
    const resUser = await pool.query(
      `SELECT id_ciudadano, codigo_recuperacion,
              (recuperacion_expira IS NOT NULL AND recuperacion_expira > NOW()) AS vigente
       FROM ciudadanos WHERE LOWER(email) = $1`,
      [correo]
    );

    if (resUser.rows.length === 0) {
      return res.status(404).json({ error: 'Cuenta no encontrada' });
    }

    const usuario = resUser.rows[0];
    if (!usuario.codigo_recuperacion || usuario.codigo_recuperacion !== codigoLimpio) {
      return res.status(400).json({ error: 'El código de recuperación es incorrecto' });
    }
    if (!usuario.vigente) {
      return res.status(400).json({ error: 'El código expiró. Solicita uno nuevo' });
    }

    const passwordHash = await bcrypt.hash(nuevaPassword, 12);
    await pool.query(
      `UPDATE ciudadanos
       SET password = $1, email_verificado = TRUE,
           codigo_recuperacion = NULL, recuperacion_expira = NULL
       WHERE id_ciudadano = $2`,
      [passwordHash, usuario.id_ciudadano]
    );

    return res.status(200).json({
      mensaje: 'Contraseña actualizada. Ya puedes iniciar sesión',
    });
  } catch (error) {
    console.error('[RESTABLECER-PASSWORD] Error:', error);
    return res.status(500).json({ error: 'No se pudo actualizar la contraseña' });
  }
};

const login = async (req, res) => {
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({ error: 'Ingresa tu correo y contraseña' });
  }
  if (!esCorreoValido(email)) {
    return res.status(400).json({ error: 'Ingresa un correo electrónico válido' });
  }

  try {
    const correo = email.trim().toLowerCase();
    const resUser = await pool.query(
      `SELECT id_ciudadano, nombre, email, password, eco_puntos_acumulados, rol, email_verificado
       FROM ciudadanos WHERE LOWER(email) = $1`,
      [correo]
    );

    if (resUser.rows.length === 0) {
      return res.status(401).json({ error: 'Correo o contraseña incorrectos' });
    }

    const usuario = resUser.rows[0];
    let passwordValida = false;
    if (typeof usuario.password === 'string' && usuario.password.startsWith('$2')) {
      passwordValida = await bcrypt.compare(password, usuario.password);
    } else {
      passwordValida = usuario.password === password;
    }

    if (!passwordValida) {
      return res.status(401).json({ error: 'Correo o contraseña incorrectos' });
    }

    if (!usuario.email_verificado) {
      const nuevoCodigo = generarCodigoSeisDigitos();
      await pool.query(
        `UPDATE ciudadanos
         SET codigo_verificacion = $1, codigo_expira = NOW() + INTERVAL '15 minutes', intentos_verificacion = 0
         WHERE id_ciudadano = $2`,
        [nuevoCodigo, usuario.id_ciudadano]
      );
      await enviarCodigoVerificacion(correo, usuario.nombre, nuevoCodigo);

      return res.status(403).json({
        error: 'Tu correo aún no está verificado. Te enviamos un código de 6 dígitos.',
        requiere_verificacion: true,
        email: correo,
      });
    }

    delete usuario.password;
    delete usuario.email_verificado;
    usuario.rol = usuario.rol || 'CIUDADANO';

    return res.json({ mensaje: 'Sesión iniciada', usuario });
  } catch (error) {
    console.error('[LOGIN] Error:', error);
    return res.status(500).json({ error: 'Error al iniciar sesión' });
  }
};

module.exports = {
  registrar,
  verificarCorreo,
  reenviarCodigo,
  solicitarRecuperacion,
  restablecerPassword,
  login,
};