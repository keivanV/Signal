const express = require('express');
const multer = require('multer');
const path = require('path');
const Message = require('../models/Message');
const { auth } = require('../middleware/auth');

const router = express.Router();

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, 'uploads/'),
  filename: (req, file, cb) => cb(null, Date.now() + '-' + file.originalname)
});
const upload = multer({ storage, limits: { fileSize: 50 * 1024 * 1024 } }); // 50MB

// Get messages between two users
router.get('/:otherUsername', auth, async (req, res) => {
  try {
    const me = req.user.username;
    const other = req.params.otherUsername;
    const messages = await Message.find({
      $or: [
        { from: me, to: other },
        { from: other, to: me }
      ]
    }).sort({ timestamp: 1 });
    res.json(messages);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Send text/emoji
router.post('/send', auth, async (req, res) => {
  try {
    const { to, content, type = 'text' } = req.body;
    const msg = new Message({
      from: req.user.username,
      to,
      content,
      type
    });
    await msg.save();
    res.json(msg);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Upload file
router.post('/upload', auth, upload.single('file'), async (req, res) => {
  try {
    if (!req.file) return res.status(400).json({ error: 'No file' });
    const { to } = req.body;
    const fileUrl = `/uploads/${req.file.filename}`;
    const msg = new Message({
      from: req.user.username,
      to,
      type: 'file',
      fileName: req.file.originalname,
      fileUrl,
      content: `File: ${req.file.originalname}`
    });
    await msg.save();
    res.json(msg);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
