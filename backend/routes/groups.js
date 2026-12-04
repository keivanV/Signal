const express = require('express');
const Group = require('../models/Group');
const Message = require('../models/Message');
const User = require('../models/User');
const { auth, adminAuth } = require('../middleware/auth');
const { body, validationResult } = require('express-validator');
const { open } = require('../utils/crypto');

const router = express.Router();

// Create group (any authenticated user or only admin? for internal, allow users)
router.post('/', auth, [
  body('name').trim().isLength({ min: 2, max: 50 }).escape(),
  body('members').isArray({ min: 1 })
], async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(400).json({ errors: errors.array() });

  try {
    const me = await User.findOne({ username: req.user.username });
    if (!me || me.active === false || me.canGroup === false) return res.status(403).json({ error: 'اجازه ساخت گروه نداری' });
    const { name, members } = req.body;
    const group = new Group({
      name,
      members: [...new Set([req.user.username, ...members])], // include creator
      admin: req.user.username
    });
    await group.save();
    res.json(group);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get my groups
router.get('/my', auth, async (req, res) => {
  try {
    const groups = await Group.find({ members: req.user.username });
    res.json(groups);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get group messages
router.get('/:groupId/messages', auth, async (req, res) => {
  try {
    const group = await Group.findById(req.params.groupId);
    if (!group || !group.members.includes(req.user.username)) {
      return res.status(403).json({ error: 'Not a member' });
    }
    const messages = await Message.find({ groupId: req.params.groupId }).sort({ timestamp: 1 });
    res.json(messages.map(open));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Admin: all groups
router.get('/', adminAuth, async (req, res) => {
  try {
    const groups = await Group.find();
    res.json(groups);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
