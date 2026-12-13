const QRCode = require('qrcode');

async function crearQR(texto) {
  if (!texto || typeof texto !== 'string') {
    throw new Error('Se requiere un texto válido para generar el código QR');
  }

  try {
    const imagenBase64 = await QRCode.toDataURL(texto, {
      errorCorrectionLevel: 'M',
      margin: 2,
      width: 260,
      color: {
        dark: '#000000',
        light: '#FFFFFF',
      },
    });

    return imagenBase64;
  } catch (error) {
    console.error('[GENERAR-QR] Error al crear el código QR:', error);
    throw error;
  }
}

module.exports = { crearQR };