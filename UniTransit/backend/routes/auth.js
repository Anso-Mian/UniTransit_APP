const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const { JWT_SECRET } = require('../middleware/auth');

const router = express.Router();

function formatUser(user) {
  return {
    id: user._id,
    uniId: user.uniId,
    name: user.name,
    role: user.role,
    savedRoutes: user.savedRoutes || [],
  };
}

function signToken(user) {
  return jwt.sign(
    { id: user._id, uniId: user.uniId, name: user.name, role: user.role },
    JWT_SECRET,
    { expiresIn: '7d' }
  );
}

// POST /api/auth/login
router.post('/login', async (req, res) => {
  try {
    const { uniId, password } = req.body;
    if (!uniId || !password) {
      return res.status(400).json({ message: 'uniId and password are required' });
    }

    const user = await User.findOne({ uniId: uniId.trim() });
    if (!user) {
      return res.status(401).json({ message: 'Invalid university ID or password' });
    }

    const isMatch = await bcrypt.compare(password, user.passwordHash);
    if (!isMatch) {
      return res.status(401).json({ message: 'Invalid university ID or password' });
    }

    const token = signToken(user);
    return res.json({ token, user: formatUser(user) });
  } catch (err) {
    return res.status(500).json({ message: 'Login failed', error: err.message });
  }
});

// POST /api/auth/register
router.post('/register', async (req, res) => {
  try {
    const { uniId, password, name, role } = req.body;
    if (!uniId || !password || !name) {
      return res.status(400).json({ message: 'uniId, password, and name are required' });
    }

    const existing = await User.findOne({ uniId: uniId.trim() });
    if (existing) {
      return res.status(409).json({ message: 'User with this uniId already exists' });
    }

    const passwordHash = await bcrypt.hash(password, 10);
    const assignedRole = role === 'admin' ? 'admin' : 'student';

    const user = await User.create({
      uniId: uniId.trim(),
      passwordHash,
      name: name.trim(),
      role: assignedRole,
      savedRoutes: [],
    });

    const token = signToken(user);
    return res.status(201).json({ token, user: formatUser(user) });
  } catch (err) {
    return res.status(500).json({ message: 'Registration failed', error: err.message });
  }
});

module.exports = router;
