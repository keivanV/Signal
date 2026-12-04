require('dotenv').config();
const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
const http = require('http');
const { Server } = require('socket.io');
const path = require('path');
const bcrypt = require('bcryptjs');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');

const authRoutes = require('./routes/auth');
const messageRoutes = require('./routes/messages');
const adminRoutes = require('./routes/admin');
const groupRoutes = require('./routes/groups');
const User = require('./models/User');
const { seal, open } = require('./utils/crypto');

const app = express();
const server = http.createServer(app);

// Security middlewares
app.use(helmet());
app.use(cors({
  origin: process.env.CORS_ORIGIN || '*', // برای سرور داخلی بهتر است محدود شود
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']
}));

const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 200, // limit each IP
  message: 'Too many requests, please try again later.'
});
app.use('/api/', limiter);

const io = new Server(server, {
  cors: { origin: process.env.CORS_ORIGIN || '*', methods: ['GET', 'POST'] }
});
app.set('io', io);

app.use(express.json({ limit: '10mb' }));
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// Routes
app.use('/api/auth', authRoutes);
app.use('/api/messages', messageRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/groups', groupRoutes);

// MongoDB
const MONGO_URI = process.env.MONGO_URI || 'mongodb://localhost:27017/iran_messenger';
mongoose.connect(MONGO_URI)
  .then(() => console.log('MongoDB connected'))
  .catch(err => console.error(err));

// Seed admin on start
async function seedAdmin() {
  const adminUsername = 'keyvan09120212280';
  const adminPassword = '@@@keyvanmedusa1376A@@@';
  let admin = await User.findOne({ username: adminUsername });
  if (!admin) {
    const hashed = await bcrypt.hash(adminPassword, 12); // higher rounds
    admin = new User({ username: adminUsername, password: hashed, isAdmin: true });
    await admin.save();
    console.log('Admin user seeded');
  }
}
seedAdmin();
seedBot();

async function seedBot() {
  let bot = await User.findOne({ username: 'adminBot' });
  if (!bot) {
    const hashed = await bcrypt.hash('bot-cannot-login-9f3a', 12);
    bot = new User({ username: 'adminBot', password: hashed, isAdmin: false });
    await bot.save();
    console.log('Support bot seeded');
  }
}

const Group = require('./models/Group');

const ADMIN = 'keyvan09120212280';
const BOT = 'adminBot';

function payloadOf(msg) {
  return open(msg);
}

// Socket.io for real-time (private + groups)
io.on('connection', (socket) => {
  console.log('User connected:', socket.id);

  socket.on('join', (username) => {
    if (!username) return;
    socket.join(String(username));
    socket.data.username = String(username);
    console.log(`${username} joined room`);
  });

  socket.on('join_group', (groupId) => {
    if (!groupId) return;
    socket.join(`group_${groupId}`);
  });

  socket.on('send_message', async (data) => {
    try {
      const Message = require('./models/Message');
      const doc = { ...data };

      if (!doc.groupId && doc.to === BOT) {
        if (doc.from === ADMIN && doc.replyTo) {
          const original = await Message.findById(doc.replyTo);
          const target = original?.ticketUser || original?.from;
          if (target && target !== ADMIN && target !== BOT) {
            doc.from = BOT;
            doc.to = target;
            doc.ticketUser = target;
          }
        } else if (doc.from !== ADMIN) {
          doc.ticketUser = doc.from;
        }
      }

      const User = require('./models/User');
      const sender = await User.findOne({ username: doc.from });
      if (sender && (sender.active === false || sender.canMessage === false)) {
        socket.emit('message_error', { error: 'اجازه ارسال پیام نداری' });
        return;
      }
      const msg = new Message(seal(doc));
      await msg.save();
      const payload = payloadOf(msg);

      socket.emit('receive_message', payload);
      io.to(ADMIN).emit('receive_message', payload);

      if (doc.groupId) {
        io.to(`group_${doc.groupId}`).emit('receive_message', payload);
        const group = await Group.findById(doc.groupId);
        if (group) {
          for (const member of group.members) {
            io.to(member).emit('receive_message', payload);
          }
        }
      } else {
        if (payload.to) io.to(String(payload.to)).emit('receive_message', payload);
        if (payload.from) io.to(String(payload.from)).emit('receive_message', payload);
        if (payload.to === BOT || payload.from === BOT || doc.to === BOT) {
          io.to(ADMIN).emit('receive_message', payload);
          io.to(BOT).emit('receive_message', payload);
        }
        io.to('admin_watch').emit('watch_message', payload);
      }
    } catch (err) {
      console.error('send_message failed', err);
      socket.emit('message_error', { error: err.message });
    }
  });

  socket.on('typing', (data) => {
    if (!data || !data.to || !data.from) return;
    io.to(String(data.to)).emit('typing', data);
    io.to('admin_watch').emit('watch_typing', data);
  });

  socket.on('join_watch', (username) => {
    if (username === ADMIN) socket.join('admin_watch');
  });

  socket.on('disconnect', () => {
    console.log('User disconnected');
  });
});

const PORT = process.env.PORT || 5000;
server.listen(PORT, () => {
  console.log(`Server running on port ${PORT} (internal secure mode)`);
});
