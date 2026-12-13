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

module.exports = { calcularPuntosReciclaje };