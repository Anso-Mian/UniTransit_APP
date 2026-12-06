require('dotenv').config();
const http = require('http');
const express = require('express');
const cors = require('cors');
const mongoose = require('mongoose');
const { Server } = require('socket.io');

const authRoutes = require('./routes/auth');
const routeRoutes = require('./routes/routes');
const alertRoutes = require('./routes/alerts');
const seedDatabase = require('./seed');

const PORT = process.env.PORT || 5000;
const MONGODB_URI =
  process.env.MONGO_URI ||
  process.env.MONGODB_URI ||
  'mongodb://127.0.0.1:27017/unitransit';

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: {
    origin: '*',
    methods: ['GET', 'POST', 'DELETE'],
  },
});

app.set('io', io);

app.use(cors());
app.use(express.json());

// REST endpoints
app.use('/api/auth', authRoutes);
app.use('/api/routes', routeRoutes);
app.use('/api/alerts', alertRoutes);

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', service: 'unitransit-backend' });
});

// Track active driver trips in memory
const activeTrips = new Map();

io.on('connection', (socket) => {
  console.log(`Socket connected: ${socket.id}`);

  // Send currently active trips to newly connected client
  if (activeTrips.size > 0) {
    socket.emit('bus:activeTrips', Array.from(activeTrips.values()));
  }

  socket.on('driver:startTrip', (data = {}) => {
    const routeKey = data.routeNumber || data.routeId || 'unknown';
    const tripInfo = {
      routeNumber: data.routeNumber || data.routeId,
      routeId: data.routeId || data.routeNumber,
      driverId: data.driverId || socket.id,
      lat: data.lat,
      lng: data.lng,
      speed: data.speed || 0,
      timestamp: data.timestamp || new Date().toISOString(),
    };
    activeTrips.set(routeKey, tripInfo);
    if (typeof tripInfo.lat === 'number' && typeof tripInfo.lng === 'number') {
      io.emit('bus:location', tripInfo);
    }
  });

  socket.on('driver:locationUpdate', (data = {}) => {
    const routeKey = data.routeNumber || data.routeId || 'unknown';
    const locationPayload = {
      routeNumber: data.routeNumber || data.routeId,
      routeId: data.routeId || data.routeNumber,
      lat: data.lat,
      lng: data.lng,
      speed: data.speed || 0,
      timestamp: data.timestamp || new Date().toISOString(),
    };
    activeTrips.set(routeKey, locationPayload);
    io.emit('bus:location', locationPayload);
  });

  socket.on('driver:endTrip', (data = {}) => {
    const routeKey = data.routeNumber || data.routeId || 'unknown';
    activeTrips.delete(routeKey);
    io.emit('bus:offline', {
      routeNumber: data.routeNumber || data.routeId,
      routeId: data.routeId || data.routeNumber,
      timestamp: new Date().toISOString(),
    });
  });

  socket.on('disconnect', () => {
    console.log(`Socket disconnected: ${socket.id}`);
  });
});

async function connectMongo() {
  try {
    await mongoose.connect(MONGODB_URI, { serverSelectionTimeoutMS: 3000 });
    console.log(`Connected to MongoDB at ${MONGODB_URI}`);
  } catch (err) {
    if (process.env.MONGO_URI || process.env.MONGODB_URI) {
      console.warn(
        `Could not connect to configured MongoDB (${MONGODB_URI}): ${err.message}. Falling back to in-memory MongoDB...`
      );
    } else {
      console.warn('Local MongoDB not reachable, starting in-memory MongoDB fallback...');
    }
    const { MongoMemoryServer } = require('mongodb-memory-server');
    const mongod = await MongoMemoryServer.create();
    const memUri = mongod.getUri();
    await mongoose.connect(memUri);
    console.log(`Connected to in-memory MongoDB at ${memUri}`);
  }
}

async function startServer() {
  try {
    await connectMongo();
    await seedDatabase();
    server.listen(PORT, () => {
      console.log(`UniTransit backend listening on port ${PORT}`);
    });
  } catch (err) {
    console.error('Failed to start server:', err);
    process.exit(1);
  }
}

startServer();
