const mongoose = require('mongoose');

const stopSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    lat: { type: Number, required: true },
    lng: { type: Number, required: true },
    arrivalTime: { type: String, required: true, trim: true },
  },
  { _id: false }
);

const transferConnectionSchema = new mongoose.Schema(
  {
    available: { type: Boolean, default: false },
    serviceName: { type: String, default: '', trim: true },
    transferStop: { type: String, default: '', trim: true },
    destination: { type: String, default: '', trim: true },
    note: { type: String, default: '', trim: true },
  },
  { _id: false }
);

const routeSchema = new mongoose.Schema(
  {
    routeNumber: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },
    name: {
      type: String,
      required: true,
      trim: true,
    },
    timings: {
      type: [String],
      default: [],
    },
    stops: {
      type: [stopSchema],
      default: [],
    },
    transferConnection: {
      type: transferConnectionSchema,
      default: () => ({ available: false }),
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Route', routeSchema);
