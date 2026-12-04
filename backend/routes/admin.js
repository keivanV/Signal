const express = require('express');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const Message = require('../models/Message');
const Group = require('../models/Group');
const { adminAuth } = require('../middleware/auth');

const router = express.Router();

// Create user
router.post('/users', adminAuth, async (req, res) => {
  try {
    const { username, password } = req.body;
    if (!username || !password) return res.status(400).json({ error: 'Username and password required' });
    if (password.length < 8) return res.status(400).json({ error: 'Password must be at least 8 characters' });

    const exists = await User.findOne({ username });
    if (exists) return res.status(400).json({ error: 'Username already exists' });

    const hashed = await bcrypt.hash(password, 12); // higher security
    const user = new User({ username, password: hashed, isAdmin: false });
    await user.save();
    res.json({ message: 'User created', username });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// List all users
router.get('/users', adminAuth, async (req, res) => {
  try {
    const users = await User.find({}, 'username isAdmin createdAt');
    res.json(users);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get all messages (full history)
router.get('/messages', adminAuth, async (req, res) => {
  try {
    const messages = await Message.find().sort({ timestamp: -1 });
    res.json(messages);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Export everything as JSON
router.get('/export', adminAuth, async (req, res) => {
  try {
    const users = await User.find({}, '-password');
    const messages = await Message.find();
    const groups = await Group.find();
    res.json({ users, messages, groups, exportedAt: new Date() });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
