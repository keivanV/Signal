const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const { JWT_SECRET } = require('../middleware/auth');

const router = express.Router();

// Login only - no register
router.post('/login', async (req, res) => {
  try {
    const { username, password } = req.body;
    const user = await User.findOne({ username });
    if (!user) return res.status(401).json({ error: 'Invalid credentials' });
    if (user.active === false) return res.status(403).json({ error: 'حساب توسط ادمین بسته شده' });

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) return res.status(401).json({ error: 'Invalid credentials' });

    const token = jwt.sign(
      { username: user.username, isAdmin: user.isAdmin },
      JWT_SECRET,
      { expiresIn: '30d' }
    );

    res.json({ token, username: user.username, isAdmin: user.isAdmin });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// List users for chat (non-admin can see usernames)
router.get('/users', async (req, res) => {
  try {
    const users = await User.find({}, 'username isAdmin blueTick tag active');
    res.json(users);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
