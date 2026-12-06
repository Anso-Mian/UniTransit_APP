const mongoose = require('mongoose');

const alertSchema = new mongoose.Schema({
  routeNumber: {
    type: String,
    required: true,
    trim: true,
  },
  type: {
    type: String,
    enum: ['delay', 'cancellation'],
    required: true,
  },
  title: {
    type: String,
    required: true,
    trim: true,
  },
  subtitle: {
    type: String,
    default: '',
    trim: true,
  },
  reason: {
    type: String,
    default: '',
    trim: true,
  },
  originalTime: {
    type: String,
    default: '',
    trim: true,
  },
  newTime: {
    type: String,
    default: '',
    trim: true,
  },
  nextBus: {
    type: String,
    default: '',
    trim: true,
  },
  createdAt: {
    type: Date,
    default: Date.now,
  },
});

module.exports = mongoose.model('Alert', alertSchema);
