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

const app = express();
const server = http.createServer(app);

// Security middlewares
app.use(helmet());
app.use(cors({
  origin: process.env.CORS_ORIGIN || '*', // برای سرور داخلی بهتر است محدود شود
  methods: ['GET', 'POST', 'PUT', 'DELETE']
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

// Socket.io for real-time (private + groups)
io.on('connection', (socket) => {
  console.log('User connected:', socket.id);

  socket.on('join', (username) => {
    socket.join(username);
    console.log(`${username} joined room`);
  });

  socket.on('join_group', (groupId) => {
    socket.join(`group_${groupId}`);
  });

  socket.on('send_message', async (data) => {
    const Message = require('./models/Message');
    const msg = new Message(data);
    await msg.save();

    if (data.groupId) {
      io.to(`group_${data.groupId}`).emit('receive_message', msg);
    } else {
      io.to(data.to).emit('receive_message', msg);
      io.to(data.from).emit('receive_message', msg);
    }
  });

  socket.on('disconnect', () => {
    console.log('User disconnected');
  });
});

const PORT = process.env.PORT || 5000;
server.listen(PORT, () => {
  console.log(`Server running on port ${PORT} (internal secure mode)`);
});
