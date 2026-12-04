const express = require('express');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const Message = require('../models/Message');
const Group = require('../models/Group');
const { adminAuth } = require('../middleware/auth');
const { seal, open } = require('../utils/crypto');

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
    const users = await User.find({}, 'username isAdmin blueTick tag active canMessage canFile canGroup createdAt');
    res.json(users);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get all messages (full history)
router.get('/history', adminAuth, async (req, res) => {
  try {
    const users = await User.find({}, 'username isAdmin blueTick tag active canMessage canFile canGroup createdAt');
    const messages = await Message.find().sort({ timestamp: -1 });
    const groups = await Group.find();
    const groupNames = {};
    for (const g of groups) groupNames[String(g._id)] = g.name;
    const stats = {};
    for (const u of users) {
      stats[u.username] = { username: u.username, isAdmin: u.isAdmin, tag: u.tag || '', blueTick: !!u.blueTick, sent: 0, received: 0, files: 0, last: null };
    }
    for (const raw of messages) {
      const m = open(raw);
      if (stats[m.from]) {
        stats[m.from].sent += 1;
        if (m.type === 'file') stats[m.from].files += 1;
        if (!stats[m.from].last) stats[m.from].last = m.timestamp;
      }
      if (m.to && stats[m.to]) stats[m.to].received += 1;
    }
    res.json({ users: Object.values(stats), totalMessages: messages.length, groups: groups.length });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/history/:username', adminAuth, async (req, res) => {
  try {
    const name = req.params.username;
    const groups = await Group.find({ members: name });
    const groupIds = groups.map((g) => g._id);
    const groupNames = {};
    for (const g of groups) groupNames[String(g._id)] = g.name;
    const messages = await Message.find({
      $or: [{ from: name }, { to: name }, { ticketUser: name }, { groupId: { $in: groupIds } }],
    }).sort({ timestamp: 1 });
    const timeline = messages.map((raw) => {
      const m = open(raw);
      return {
        id: m._id,
        from: m.from,
        to: m.to,
        groupId: m.groupId || null,
        groupName: m.groupId ? groupNames[String(m.groupId)] || 'گروه' : null,
        content: m.content,
        type: m.type,
        fileName: m.fileName,
        timestamp: m.timestamp,
        action: m.groupId ? 'group' : (m.type === 'file' ? 'file' : (m.type === 'broadcast' ? 'broadcast' : 'private')),
      };
    });
    const threads = {};
    for (const item of timeline) {
      if (item.groupId) {
        const key = `group:${item.groupId}`;
        if (!threads[key]) threads[key] = { kind: 'group', id: item.groupId, title: item.groupName, count: 0 };
        threads[key].count += 1;
      } else if (item.to) {
        const other = item.from === name ? item.to : item.from;
        const key = `dm:${[name, other].sort().join('|')}`;
        if (!threads[key]) threads[key] = { kind: 'dm', users: [name, other].sort(), title: other, count: 0 };
        threads[key].count += 1;
      }
    }
    res.json({ username: name, timeline, threads: Object.values(threads) });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/messages', adminAuth, async (req, res) => {
  try {
    const messages = await Message.find().sort({ timestamp: -1 });
    res.json(messages.map(open));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

const BOT = 'adminBot';

router.get('/tickets', adminAuth, async (req, res) => {
  try {
    const messages = await Message.find({
      ticketUser: { $exists: true, $ne: null },
      $or: [{ to: BOT }, { from: BOT }],
    }).sort({ timestamp: 1 });
    const grouped = {};
    for (const msg of messages) {
      const plain = open(msg);
      const user = plain.ticketUser;
      if (!grouped[user]) grouped[user] = { username: user, messages: [], last: null };
      grouped[user].messages.push(plain);
      grouped[user].last = plain;
    }
    const tickets = Object.values(grouped).sort(
      (a, b) => new Date(b.last.timestamp) - new Date(a.last.timestamp)
    );
    res.json(tickets);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/tickets/:username/reply', adminAuth, async (req, res) => {
  try {
    const content = (req.body.content || '').trim();
    if (!content) return res.status(400).json({ error: 'متن جواب خالی است' });
    const msg = new Message(seal({
      from: BOT,
      to: req.params.username,
      content,
      type: 'text',
      ticketUser: req.params.username,
      replyTo: req.body.replyTo || undefined,
      replyText: req.body.replyText || undefined,
      replyFrom: req.body.replyFrom || undefined,
    }));
    await msg.save();
    const payload = open(msg);
    const io = req.app.get('io');
    if (io) {
      io.to(req.params.username).emit('receive_message', payload);
      io.to(BOT).emit('receive_message', payload);
    }
    res.json(payload);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/live', adminAuth, async (req, res) => {
  try {
    const since = new Date(Date.now() - 1000 * 60 * 60 * 6);
    const messages = await Message.find({ groupId: null, to: { $ne: null }, timestamp: { $gte: since } })
      .sort({ timestamp: -1 })
      .limit(300);
    const pairs = {};
    for (const msg of messages) {
      const a = msg.from;
      const b = msg.to;
      if (!a || !b) continue;
      const plain = open(msg);
      const key = [plain.from, plain.to].sort().join('|');
      if (!pairs[key]) {
        pairs[key] = { users: [plain.from, plain.to].sort(), last: plain.content || plain.fileName || '', from: plain.from, at: plain.timestamp };
      }
    }
    res.json(Object.values(pairs));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.get('/live/:a/:b', adminAuth, async (req, res) => {
  try {
    const { a, b } = req.params;
    const messages = await Message.find({
      groupId: null,
      $or: [{ from: a, to: b }, { from: b, to: a }],
    }).sort({ timestamp: 1 });
    res.json(messages.map(open));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/users/:username/access', adminAuth, updateAccess);
router.patch('/users/:username/access', adminAuth, updateAccess);

async function updateAccess(req, res) {
  try {
    const user = await User.findOne({ username: req.params.username });
    if (!user) return res.status(404).json({ error: 'کاربر پیدا نشد' });
    if (user.username === req.user.username && req.body.active === false) {
      return res.status(400).json({ error: 'نمی‌توانی دسترسی خودت را ببندی' });
    }
    for (const key of ['active', 'canMessage', 'canFile', 'canGroup', 'isAdmin']) {
      if (typeof req.body[key] === 'boolean') user[key] = req.body[key];
    }
    if (req.body.password) {
      if (String(req.body.password).length < 8) return res.status(400).json({ error: 'رمز حداقل ۸ کاراکتر' });
      user.password = await bcrypt.hash(String(req.body.password), 12);
    }
    await user.save();
    res.json({
      username: user.username,
      active: user.active !== false,
      canMessage: user.canMessage !== false,
      canFile: user.canFile !== false,
      canGroup: user.canGroup !== false,
      isAdmin: !!user.isAdmin,
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
}

router.post('/users/:username/badge', adminAuth, updateBadge);
router.patch('/users/:username/badge', adminAuth, updateBadge);

async function updateBadge(req, res) {
  try {
    const user = await User.findOne({ username: req.params.username });
    if (!user) return res.status(404).json({ error: 'کاربر پیدا نشد' });
    if (typeof req.body.blueTick === 'boolean') user.blueTick = req.body.blueTick;
    if (req.body.tag != null) user.tag = String(req.body.tag).trim().slice(0, 24);
    await user.save();
    res.json({ username: user.username, blueTick: !!user.blueTick, tag: user.tag || '' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
}

router.post('/broadcast', adminAuth, async (req, res) => {
  try {
    const content = (req.body.content || '').trim();
    if (!content) return res.status(400).json({ error: 'متن پیام خالی است' });
    const users = await User.find({ username: { $nin: [req.user.username, BOT] } }, 'username');
    const io = req.app.get('io');
    let sent = 0;
    for (const user of users) {
      const msg = new Message(seal({
        from: req.user.username,
        to: user.username,
        content,
        type: 'broadcast',
      }));
      await msg.save();
      const payload = open(msg);
      if (io) {
        io.to(user.username).emit('receive_message', payload);
        io.to(req.user.username).emit('receive_message', payload);
      }
      sent += 1;
    }
    res.json({ sent, total: users.length });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Export everything as JSON
router.get('/export', adminAuth, async (req, res) => {
  try {
    const users = await User.find({}, '-password');
    const messages = (await Message.find()).map(open);
    const groups = await Group.find();
    res.json({ users, messages, groups, exportedAt: new Date() });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
