const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

function loadKey() {
  if (process.env.MESSAGE_KEY && process.env.MESSAGE_KEY.length >= 16) {
    return crypto.createHash('sha256').update(process.env.MESSAGE_KEY).digest();
  }
  const file = path.join(__dirname, '..', '.message-key');
  if (fs.existsSync(file)) return Buffer.from(fs.readFileSync(file, 'utf8').trim(), 'hex');
  const key = crypto.randomBytes(32);
  fs.writeFileSync(file, key.toString('hex'), { mode: 0o600 });
  console.log('Message encryption key created at .message-key — keep this file secret');
  return key;
}

const KEY = loadKey();

function encrypt(text) {
  if (text == null || text === '') return text;
  const raw = String(text);
  if (raw.startsWith('enc1:')) return raw;
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', KEY, iv);
  const data = Buffer.concat([cipher.update(raw, 'utf8'), cipher.final()]);
  const tag = cipher.getAuthTag();
  return `enc1:${iv.toString('hex')}:${tag.toString('hex')}:${data.toString('hex')}`;
}

function decrypt(text) {
  if (text == null || text === '') return text;
  const raw = String(text);
  if (!raw.startsWith('enc1:')) return raw;
  const parts = raw.split(':');
  if (parts.length !== 4) return raw;
  const iv = Buffer.from(parts[1], 'hex');
  const tag = Buffer.from(parts[2], 'hex');
  const data = Buffer.from(parts[3], 'hex');
  const decipher = crypto.createDecipheriv('aes-256-gcm', KEY, iv);
  decipher.setAuthTag(tag);
  return Buffer.concat([decipher.update(data), decipher.final()]).toString('utf8');
}

function seal(doc) {
  const next = { ...doc };
  if (next.content) next.content = encrypt(next.content);
  if (next.fileName) next.fileName = encrypt(next.fileName);
  if (next.replyText) next.replyText = encrypt(next.replyText);
  return next;
}

function open(msg) {
  const data = msg && msg.toObject ? msg.toObject() : { ...(msg || {}) };
  data.content = decrypt(data.content);
  data.fileName = decrypt(data.fileName);
  data.replyText = decrypt(data.replyText);
  if (data._id) data._id = String(data._id);
  if (data.groupId) data.groupId = String(data.groupId);
  if (data.replyTo) data.replyTo = String(data.replyTo);
  return data;
}

module.exports = { encrypt, decrypt, seal, open };
