const nodemailer = require('nodemailer');

const transporter = nodemailer.createTransport({
  host: process.env.SMTP_HOST || 'smtp.gmail.com',
  port: Number(process.env.SMTP_PORT || 465),
  secure: process.env.SMTP_SECURE !== 'false',
  auth: {
    user: process.env.SMTP_USER,
    pass: process.env.SMTP_PASS,
  },
});

function generarCodigoSeisDigitos() {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

async function enviarCodigoCorreo(emailDestino, nombreDestino, codigo, tipo = 'VERIFICACION') {
  const remitente = process.env.SMTP_FROM_NAME
    ? `"${process.env.SMTP_FROM_NAME}" <${process.env.SMTP_USER}>`
    : process.env.SMTP_USER;

  const esRecuperacion = tipo === 'RECUPERACION';
  const asunto = esRecuperacion
    ? 'Recuperar contraseña • Eco-Puntos Quito'
    : 'Código de verificación • Eco-Puntos Quito';
  const titulo = esRecuperacion
    ? 'Restablece tu contraseña con este código:'
    : 'Confirma tu correo electrónico con este código:';

  await transporter.sendMail({
    from: remitente,
    to: emailDestino,
    subject: asunto,
    text: `Hola ${nombreDestino || 'Ciudadano'}, ${titulo} ${codigo}. Expira en 15 minutos.`,
    html: `
      <div style="font-family: Arial, sans-serif; background: #0e1210; color: #f9fafb; padding: 24px; border-radius: 12px;">
        <h2 style="color: #10b981; margin-top: 0;">Eco-Puntos Quito</h2>
        <p>Hola <strong>${nombreDestino || 'Ciudadano'}</strong>, ${titulo}</p>
        <div style="font-size: 28px; font-weight: bold; letter-spacing: 6px; color: #34d399; background: #171d1a; padding: 14px 20px; border-radius: 10px; display: inline-block; margin: 12px 0;">
          ${codigo}
        </div>
        <p style="color: #9ca3af; font-size: 13px;">Este código vence en 15 minutos. Si no solicitaste esto, ignora este mensaje.</p>
      </div>
    `,
  });
}

module.exports = {
  generarCodigoSeisDigitos,
  enviarCodigoVerificacion: (email, nombre, codigo) =>
    enviarCodigoCorreo(email, nombre, codigo, 'VERIFICACION'),
  enviarCodigoRecuperacion: (email, nombre, codigo) =>
    enviarCodigoCorreo(email, nombre, codigo, 'RECUPERACION'),
};