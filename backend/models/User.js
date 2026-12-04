const mongoose = require('mongoose');

const userSchema = new mongoose.Schema({
  username: { type: String, required: true, unique: true, trim: true },
  password: { type: String, required: true },
  isAdmin: { type: Boolean, default: false },
  active: { type: Boolean, default: true },
  canMessage: { type: Boolean, default: true },
  canFile: { type: Boolean, default: true },
  canGroup: { type: Boolean, default: true },
  blueTick: { type: Boolean, default: false },
  tag: { type: String, default: '' },
  createdAt: { type: Date, default: Date.now }
});

module.exports = mongoose.model('User', userSchema);
