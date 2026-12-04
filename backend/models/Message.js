const mongoose = require('mongoose');

const messageSchema = new mongoose.Schema({
  from: { type: String, required: true }, // username
  to: { type: String },                   // username for private, null for group
  groupId: { type: mongoose.Schema.Types.ObjectId, ref: 'Group' }, // for group messages
  content: { type: String },              // text or emoji
  type: { type: String, enum: ['text', 'emoji', 'file'], default: 'text' },
  fileName: { type: String },
  fileUrl: { type: String },
  readBy: [{ type: String }],             // usernames who read it
  timestamp: { type: Date, default: Date.now }
});

module.exports = mongoose.model('Message', messageSchema);
