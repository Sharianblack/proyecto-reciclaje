const express = require('express');
const cors = require('cors');
require('dotenv').config();
require('./config/db');

const authRoutes = require('./routes/auth.routes');
const reciclajeRoutes = require('./routes/reciclaje.routes');
const recompensasRoutes = require('./routes/recompensas.routes');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());
app.use(express.static('public'));

app.get('/', (req, res) => {
  res.send('Servidor de reciclaje activo');
});

app.use('/api', authRoutes);
app.use('/api', reciclajeRoutes);
app.use('/api', recompensasRoutes);

app.listen(PORT, () => {
  console.log(`Servidor de reciclaje corriendo en http://localhost:${PORT}`);
});