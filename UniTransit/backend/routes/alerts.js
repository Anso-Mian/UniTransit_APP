const express = require('express');
const Alert = require('../models/Alert');
const { authenticate, requireAdmin } = require('../middleware/auth');

const router = express.Router();

// GET /api/alerts
router.get('/', async (req, res) => {
  try {
    const alerts = await Alert.find().sort({ createdAt: -1 });
    return res.json(alerts);
  } catch (err) {
    return res.status(500).json({ message: 'Failed to fetch alerts', error: err.message });
  }
});

// POST /api/alerts (admin)
router.post('/', authenticate, requireAdmin, async (req, res) => {
  try {
    const {
      routeNumber,
      type,
      title,
      subtitle,
      reason,
      originalTime,
      newTime,
      nextBus,
    } = req.body;

    if (!routeNumber || !type || !title) {
      return res.status(400).json({ message: 'routeNumber, type, and title are required' });
    }

    if (!['delay', 'cancellation'].includes(type)) {
      return res.status(400).json({ message: "type must be 'delay' or 'cancellation'" });
    }

    const alert = await Alert.create({
      routeNumber: routeNumber.trim(),
      type,
      title: title.trim(),
      subtitle: subtitle || '',
      reason: reason || '',
      originalTime: originalTime || '',
      newTime: newTime || '',
      nextBus: nextBus || '',
    });

    const io = req.app.get('io');
    if (io) {
      const allAlerts = await Alert.find().sort({ createdAt: -1 });
      io.emit('alerts:updated', { action: 'created', alert, alerts: allAlerts });
    }

    return res.status(201).json(alert);
  } catch (err) {
    return res.status(500).json({ message: 'Failed to create alert', error: err.message });
  }
});

// DELETE /api/alerts/:id (admin)
router.delete('/:id', authenticate, requireAdmin, async (req, res) => {
  try {
    const deleted = await Alert.findByIdAndDelete(req.params.id);
    if (!deleted) {
      return res.status(404).json({ message: 'Alert not found' });
    }

    const io = req.app.get('io');
    if (io) {
      const allAlerts = await Alert.find().sort({ createdAt: -1 });
      io.emit('alerts:updated', { action: 'deleted', alertId: req.params.id, alerts: allAlerts });
    }

    return res.json({ message: 'Alert deleted', id: req.params.id });
  } catch (err) {
    return res.status(500).json({ message: 'Failed to delete alert', error: err.message });
  }
});

module.exports = router;
