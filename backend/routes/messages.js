const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const Message = require('../models/Message');
const User = require('../models/User');
const { auth } = require('../middleware/auth');
const { seal, open } = require('../utils/crypto');

const router = express.Router();

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, 'uploads/'),
  filename: (req, file, cb) => cb(null, Date.now() + '-' + file.originalname)
});
const upload = multer({ storage, limits: { fileSize: 50 * 1024 * 1024 } }); // 50MB

router.get('/file/:filename/meta', auth, async (req, res) => {
  const safe = path.basename(req.params.filename);
  const filePath = path.join(__dirname, '..', 'uploads', safe);
  if (!fs.existsSync(filePath)) return res.status(404).json({ error: 'File not found' });
  const stat = fs.statSync(filePath);
  res.json({ size: stat.size, name: safe });
});

// Parallel range download: supports HTTP Range so the client can pull chunks at once.
router.get('/file/:filename', auth, async (req, res) => {
  try {
    const safe = path.basename(req.params.filename);
    const filePath = path.join(__dirname, '..', 'uploads', safe);
    if (!fs.existsSync(filePath)) return res.status(404).json({ error: 'File not found' });
    const stat = fs.statSync(filePath);
    const total = stat.size;
    const downloadName = req.query.name ? path.basename(String(req.query.name)) : safe;
    res.setHeader('Accept-Ranges', 'bytes');
    res.setHeader('Cache-Control', 'private, max-age=3600');
    res.setHeader('Content-Disposition', `attachment; filename="${encodeURIComponent(downloadName)}"`);

    const range = req.headers.range;
    if (range) {
      const match = /bytes=(\d*)-(\d*)/.exec(range);
      let start = match && match[1] ? parseInt(match[1], 10) : 0;
      let end = match && match[2] ? parseInt(match[2], 10) : total - 1;
      if (Number.isNaN(start) || start < 0) start = 0;
      if (Number.isNaN(end) || end >= total) end = total - 1;
      if (start > end) return res.status(416).end();
      res.status(206);
      res.setHeader('Content-Range', `bytes ${start}-${end}/${total}`);
      res.setHeader('Content-Length', end - start + 1);
      fs.createReadStream(filePath, { start, end, highWaterMark: 256 * 1024 }).pipe(res);
      return;
    }

    res.setHeader('Content-Length', total);
    fs.createReadStream(filePath, { highWaterMark: 256 * 1024 }).pipe(res);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

const BOT = 'adminBot';
const ADMIN = 'keyvan09120212280';

router.get('/unread', auth, async (req, res) => {
  try {
    const me = req.user.username;
    const direct = await Message.find({ to: me, groupId: null, readBy: { $ne: me } });
    const chats = {};
    for (const m of direct) {
      const key = m.from || 'unknown';
      chats[key] = (chats[key] || 0) + 1;
    }
    if (req.user.isAdmin || me === ADMIN) {
      const tickets = await Message.find({ to: BOT, from: { $ne: ADMIN }, groupId: null, readBy: { $ne: me } });
      if (tickets.length) chats[BOT] = tickets.length;
    }
    const groups = await Message.find({ groupId: { $ne: null }, from: { $ne: me }, readBy: { $ne: me } });
    const groupCounts = {};
    for (const m of groups) {
      const id = String(m.groupId);
      groupCounts[id] = (groupCounts[id] || 0) + 1;
    }
    res.json({ chats, groups: groupCounts });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/read/:otherUsername', auth, async (req, res) => {
  try {
    const me = req.user.username;
    const other = req.params.otherUsername;
    if ((req.user.isAdmin || me === ADMIN) && other === BOT) {
      await Message.updateMany(
        { to: BOT, from: { $ne: ADMIN }, groupId: null, readBy: { $ne: me } },
        { $addToSet: { readBy: me } }
      );
      return res.json({ ok: true });
    }
    await Message.updateMany(
      { from: other, to: me, groupId: null, readBy: { $ne: me } },
      { $addToSet: { readBy: me } }
    );
    const io = req.app.get('io');
    if (io) io.to(other).emit('messages_read', { by: me, peer: other });
    res.json({ ok: true });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

router.post('/read-group/:groupId', auth, async (req, res) => {
  try {
    const me = req.user.username;
    await Message.updateMany(
      { groupId: req.params.groupId, from: { $ne: me }, readBy: { $ne: me } },
      { $addToSet: { readBy: me } }
    );
    res.json({ ok: true });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get messages between two users
router.get('/:otherUsername', auth, async (req, res) => {
  try {
    const me = req.user.username;
    const other = req.params.otherUsername;
    if (other === BOT) {
      const isAdmin = req.user.isAdmin || me === ADMIN;
      const query = isAdmin
        ? { $or: [{ to: BOT }, { from: BOT }, { ticketUser: { $exists: true, $ne: null } }] }
        : { $or: [{ from: me, to: BOT }, { from: BOT, to: me }] };
      const messages = await Message.find(query).sort({ timestamp: 1 });
      return res.json(messages.map(open));
    }
    const messages = await Message.find({
      $or: [
        { from: me, to: other },
        { from: other, to: me }
      ]
    }).sort({ timestamp: 1 });
    res.json(messages.map(open));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Send text/emoji
router.post('/send', auth, async (req, res) => {
  try {
    const { to, content, type = 'text' } = req.body;
    const me = await User.findOne({ username: req.user.username });
    if (!me || me.active === false || me.canMessage === false) return res.status(403).json({ error: 'اجازه ارسال پیام نداری' });
    const msg = new Message(seal({
      from: req.user.username,
      to,
      content,
      type
    }));
    await msg.save();
    res.json(open(msg));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Upload file
router.post('/upload', auth, upload.single('file'), async (req, res) => {
  try {
    if (!req.file) return res.status(400).json({ error: 'No file' });
    const me = await User.findOne({ username: req.user.username });
    if (!me || me.active === false || me.canFile === false) return res.status(403).json({ error: 'اجازه ارسال فایل نداری' });
    const { to } = req.body;
    const fileUrl = `/uploads/${req.file.filename}`;
    const msg = new Message(seal({
      from: req.user.username,
      to,
      type: 'file',
      fileName: req.file.originalname,
      fileUrl,
      content: `File: ${req.file.originalname}`
    }));
    await msg.save();
    res.json(open(msg));
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
