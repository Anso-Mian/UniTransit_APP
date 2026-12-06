require('dotenv').config();
const bcrypt = require('bcryptjs');
const mongoose = require('mongoose');
const User = require('./models/User');
const Route = require('./models/Route');
const Alert = require('./models/Alert');

async function seedDatabase() {
  const userCount = await User.countDocuments();
  const routeCount = await Route.countDocuments();
  const alertCount = await Alert.countDocuments();

  if (userCount === 0) {
    const studentHash = await bcrypt.hash('123456', 10);
    const adminHash = await bcrypt.hash('admin123', 10);

    await User.insertMany([
      {
        uniId: '24F-0779',
        passwordHash: studentHash,
        name: 'Alia',
        role: 'student',
        savedRoutes: ['Route 3', 'Route 5'],
      },
      {
        uniId: '24F-6061',
        passwordHash: studentHash,
        name: 'Faizan',
        role: 'student',
        savedRoutes: ['Route 7'],
      },
      {
        uniId: 'ADMIN-01',
        passwordHash: adminHash,
        name: 'Transport Office',
        role: 'admin',
        savedRoutes: [],
      },
    ]);
    console.log('Seeded initial users');
  }

  if (routeCount === 0) {
    await Route.insertMany([
      {
        routeNumber: 'Route 3',
        name: 'Campus Main Gate - Allied Mor',
        timings: ['8:15 AM', '1:30 PM', '4:30 PM'],
        stops: [
          { name: 'Campus Main Gate', lat: 31.4815, lng: 73.079, arrivalTime: '8:15 AM' },
          { name: 'Canal Road', lat: 31.448, lng: 73.095, arrivalTime: '8:30 AM' },
          { name: 'Allied Mor', lat: 31.425, lng: 73.085, arrivalTime: '8:45 AM' },
        ],
        transferConnection: {
          available: true,
          serviceName: 'Green Electric Bus Route 1',
          transferStop: 'Allied Mor Stop',
          destination: 'Clock Tower',
          note: 'Board Green Electric Bus Route 1 at Allied Mor Stop to reach Clock Tower.',
        },
      },
      {
        routeNumber: 'Route 5',
        name: 'Campus Main Gate - GTS Bus Station',
        timings: ['8:40 AM', '2:00 PM', '5:00 PM'],
        stops: [
          { name: 'Campus Main Gate', lat: 31.4815, lng: 73.079, arrivalTime: '8:40 AM' },
          { name: 'Kohinoor', lat: 31.418, lng: 73.112, arrivalTime: '8:55 AM' },
          { name: 'GTS Bus Station', lat: 31.4105, lng: 73.0795, arrivalTime: '9:10 AM' },
        ],
        transferConnection: {
          available: true,
          serviceName: 'Orange Line Metro Station',
          transferStop: 'GTS Bus Station',
          destination: 'Metro Terminal',
          note: 'Connect to Orange Line Metro Station prototype from GTS Bus Station.',
        },
      },
      {
        routeNumber: 'Route 7',
        name: 'Campus Back Gate - Nashatabad',
        timings: ['8:45 AM', '3:15 PM'],
        stops: [
          { name: 'Campus Back Gate', lat: 31.4835, lng: 73.077, arrivalTime: '8:45 AM' },
          { name: 'Sargodha Road', lat: 31.46, lng: 73.065, arrivalTime: '9:00 AM' },
          { name: 'Nashatabad', lat: 31.44, lng: 73.055, arrivalTime: '9:15 AM' },
        ],
        transferConnection: {
          available: false,
          serviceName: '',
          transferStop: '',
          destination: '',
          note: '',
        },
      },
    ]);
    console.log('Seeded initial routes');
  }

  if (alertCount === 0) {
    await Alert.insertMany([
      {
        routeNumber: 'Route 3',
        type: 'delay',
        title: 'Route 3 Delayed by 10 Minutes',
        subtitle: 'Campus Main Gate -> Allied Mor',
        reason: 'Traffic near Clock Tower',
        originalTime: '8:15 AM',
        newTime: '8:25 AM',
        nextBus: '1:30 PM',
      },
      {
        routeNumber: 'Route 5',
        type: 'cancellation',
        title: 'Route 5 (8:40 AM) Trip Cancelled',
        subtitle: 'Campus Main Gate -> GTS Bus Station',
        reason: 'Bus out of service',
        originalTime: '8:40 AM',
        newTime: '',
        nextBus: '2:00 PM',
      },
    ]);
    console.log('Seeded initial alerts');
  }
}

if (require.main === module) {
  const uri =
    process.env.MONGO_URI ||
    process.env.MONGODB_URI ||
    'mongodb://127.0.0.1:27017/unitransit';
  mongoose
    .connect(uri)
    .then(async () => {
      console.log('Connected to MongoDB for seeding');
      await seedDatabase();
      await mongoose.disconnect();
      process.exit(0);
    })
    .catch((err) => {
      console.error('Seed error:', err);
      process.exit(1);
    });
}

module.exports = seedDatabase;
