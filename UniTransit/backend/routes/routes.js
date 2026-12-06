const express = require('express');
const Route = require('../models/Route');
const { authenticate, requireAdmin } = require('../middleware/auth');

const router = express.Router();

// GET /api/routes
router.get('/', async (req, res) => {
  try {
    const routes = await Route.find().sort({ routeNumber: 1 });
    return res.json(routes);
  } catch (err) {
    return res.status(500).json({ message: 'Failed to fetch routes', error: err.message });
  }
});

// GET /api/routes/search?from=&to=
router.get('/search', async (req, res) => {
  try {
    const fromQuery = (req.query.from || '').trim().toLowerCase();
    const toQuery = (req.query.to || '').trim().toLowerCase();

    const allRoutes = await Route.find().sort({ routeNumber: 1 });

    if (!fromQuery && !toQuery) {
      return res.json({ matches: allRoutes, alternatives: [] });
    }

    const matches = [];

    for (const route of allRoutes) {
      const stops = route.stops || [];
      const fromIndex = fromQuery
        ? stops.findIndex((s) => s.name.toLowerCase().includes(fromQuery))
        : 0;

      if (fromIndex === -1) continue;

      if (!toQuery) {
        matches.push({
          route,
          boardingStop: stops[fromIndex],
          dropoffStop: stops[stops.length - 1] || null,
          transferRequired: false,
        });
        continue;
      }

      const toIndex = stops.findIndex(
        (s, idx) => idx >= fromIndex && s.name.toLowerCase().includes(toQuery)
      );

      if (toIndex !== -1) {
        matches.push({
          route,
          boardingStop: stops[fromIndex],
          dropoffStop: stops[toIndex],
          transferRequired: false,
        });
        continue;
      }

      // Check transferConnection destination (e.g., Clock Tower via Allied Mor)
      const tc = route.transferConnection;
      if (
        tc &&
        tc.available &&
        ((tc.destination && tc.destination.toLowerCase().includes(toQuery)) ||
          (tc.serviceName && tc.serviceName.toLowerCase().includes(toQuery)))
      ) {
        const transferStopObj =
          stops.find((s) =>
            tc.transferStop
              ? s.name.toLowerCase().includes(tc.transferStop.toLowerCase().replace(' stop', ''))
              : false
          ) || stops[stops.length - 1];

        matches.push({
          route,
          boardingStop: stops[fromIndex],
          dropoffStop: transferStopObj,
          transferRequired: true,
          transferConnection: tc,
        });
      }
    }

    // Provide nearest alternative stops if no direct match found
    const alternatives =
      matches.length === 0
        ? allRoutes.map((r) => ({
            routeNumber: r.routeNumber,
            name: r.name,
            stops: r.stops.map((s) => s.name),
          }))
        : [];

    return res.json({ matches, alternatives });
  } catch (err) {
    return res.status(500).json({ message: 'Route search failed', error: err.message });
  }
});

// POST /api/routes (admin)
router.post('/', authenticate, requireAdmin, async (req, res) => {
  try {
    const { routeNumber, name, timings, stops, transferConnection } = req.body;
    if (!routeNumber || !name) {
      return res.status(400).json({ message: 'routeNumber and name are required' });
    }

    const existing = await Route.findOne({ routeNumber: routeNumber.trim() });
    if (existing) {
      return res.status(409).json({ message: 'Route with this routeNumber already exists' });
    }

    const route = await Route.create({
      routeNumber: routeNumber.trim(),
      name: name.trim(),
      timings: Array.isArray(timings) ? timings : [],
      stops: Array.isArray(stops) ? stops : [],
      transferConnection: transferConnection || { available: false },
    });

    return res.status(201).json(route);
  } catch (err) {
    return res.status(500).json({ message: 'Failed to create route', error: err.message });
  }
});

module.exports = router;
