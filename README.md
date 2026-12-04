# Signal

**A private, realtime messenger for closed networks.**

Signal is an internal chat system with a Flutter client and a Node.js backend. Accounts are issued by an administrator. Messages move in realtime, files transfer in parallel, and message text is encrypted before it is written to the database.

<p align="center">
  <img src="https://img.shields.io/badge/client-Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/server-Node.js-339933?style=for-the-badge&logo=node.js&logoColor=white" alt="Node.js" />
  <img src="https://img.shields.io/badge/database-MongoDB-47A248?style=for-the-badge&logo=mongodb&logoColor=white" alt="MongoDB" />
  <img src="https://img.shields.io/badge/realtime-Socket.IO-010101?style=for-the-badge&logo=socket.io&logoColor=white" alt="Socket.IO" />
  <img src="https://img.shields.io/badge/crypto-AES--256--GCM-111111?style=for-the-badge" alt="AES-256-GCM" />
  <img src="https://img.shields.io/badge/downloads-parallel%20range-7FDBFF?style=for-the-badge" alt="Parallel downloads" />
</p>

---

## Gallery

<table>
  <tr>
    <td align="center"><img src="asset/1.png" width="240" alt="Screen 1" /><br /><sub>1</sub></td>
    <td align="center"><img src="asset/2.png" width="240" alt="Screen 2" /><br /><sub>2</sub></td>
    <td align="center"><img src="asset/3.png" width="240" alt="Screen 3" /><br /><sub>3</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="asset/4.png" width="240" alt="Screen 4" /><br /><sub>4</sub></td>
    <td align="center"><img src="asset/5.png" width="240" alt="Screen 5" /><br /><sub>5</sub></td>
    <td align="center"><img src="asset/6.png" width="240" alt="Screen 6" /><br /><sub>6</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="asset/7.png" width="240" alt="Screen 7" /><br /><sub>7</sub></td>
    <td align="center"><img src="asset/8.png" width="240" alt="Screen 8" /><br /><sub>8</sub></td>
    <td align="center"><img src="asset/9.png" width="240" alt="Screen 9" /><br /><sub>9</sub></td>
  </tr>
</table>

---

## Why Signal

Most messengers assume anyone can sign up. Signal does the opposite.

- Only an administrator can create an account.
- Usernames are unique.
- There is no public registration.
- The admin can watch, audit, broadcast, badge, and revoke access.
- Message bodies are sealed at rest, so a raw database dump is not readable text.
- File downloads are split into parallel ranges so large files arrive faster.

It is built for a private network: a team, an office, or an intranet where membership should be deliberate.

---

## Features

### Conversations

- Private chats and group chats
- Realtime delivery over Socket.IO, with polling as a fallback
- Reply to any message, in private chats, groups, and tickets
- Emoji picker
- Read receipts: one tick when sent, two blue ticks when the other side has read it
- Unread badges on each chat, plus desktop and in-app notifications
- Typing awareness in monitored rooms
- Per-chat accent color and a code-editor atmosphere
- Shaking Signal mark with a matching bolt on login, home, and chat

### Blue tick and tags

The administrator can mark a user as verified.

- Grant or remove a blue tick next to any username
- Attach a custom tag, including `scammer`, or clear it
- The badge is visible in the chat list and inside the conversation
- Broadcasts use a separate official template so they are not mistaken for a normal message

### Files and fast downloads

Uploads and downloads are treated as transfers, not silent background jobs.

- Send files from the chat composer
- Large downloads use **parallel HTTP Range requests**, four chunks at once
- Small files use a single stream; larger files are split, fetched together, then joined
- An animated overlay shows progress, speed, and a clear finished state
- The admin can download a file while watching a room, without marking it read

### Support desk

- A pinned support bot at the top of the home screen
- Users open a ticket by chatting with the bot
- The administrator answers from a ticket inbox
- The bot uses a dedicated avatar

### Admin console

| Area | What the admin can do |
| --- | --- |
| Accounts | Create a username and password. Users cannot register themselves. |
| Access | Enable or disable an account. Allow or deny messaging, files, and group creation. Reset a password. |
| Blue tick | Give or take the verified badge. |
| Tags | Set any short tag, including `scammer`. |
| Broadcast | Send an official message to every user. |
| Live watch | See who is talking to whom and open the room silently. Watching does not set the second tick. |
| History | Open any user's full timeline: private chats, groups, files, and tickets, from the first message. |
| Export | Download users, messages, and groups as JSON. |

The administrator account is seeded by the server. Keep those credentials out of the repository.

---

## Security

Signal is a controlled internal system, not a public anonymous messenger.

### Encryption at rest

Message content, file names, and reply text are encrypted with **AES-256-GCM** before they are stored in MongoDB.

- Each value gets a random 12-byte IV and an authentication tag.
- Stored fields look like `enc1:<iv>:<tag>:<ciphertext>`.
- The key lives in `backend/.message-key`, or in `MESSAGE_KEY` if you set it.
- The server decrypts only when an authorized client or the admin console requests the data.
- Plaintext is never written to the message collection.

This is **encryption at rest**. It protects the database. It is not end-to-end encryption: the server can still read messages in order to deliver them and to power the admin tools.

### Access control

- No open signup. An account exists only after an admin creates it.
- Passwords are hashed with bcrypt before storage.
- Login returns a JWT. Protected routes require that token.
- Admin routes require an admin token.
- Disabled accounts cannot log in.
- A user without message, file, or group permission is rejected by the API and by the socket layer.

### Transport and abuse limits

- Helmet sets baseline HTTP security headers.
- A rate limiter guards the API.
- CORS can be locked to your own origin.
- Uploaded file names are sanitized, and downloads require authentication.
- The message key file should be mode `0600` and must never be committed.

### What is not encrypted

Sender, recipient, timestamps, and the file bytes on disk are not sealed by the message cipher. Treat the server, the key file, and the uploads folder as sensitive.

---

## Stack

| Layer | Technology |
| --- | --- |
| Client | Flutter, desktop and Android |
| Server | Node.js, Express |
| Realtime | Socket.IO |
| Database | MongoDB, Mongoose |
| Auth | JWT, bcrypt |
| Files | Multer, parallel HTTP Range downloads |
| Crypto | Node `crypto`, AES-256-GCM |

---

## Project layout

```text
signal/
├── README.md
├── asset/                 screenshots 1.png … 9.png
├── frontend/              Flutter app
│   ├── lib/
│   └── android-icons/     launcher icons
└── backend/
    ├── server.js
    ├── routes/
    ├── models/
    ├── utils/crypto.js
    └── uploads/
```

---

## Run it

### Backend

```bash
cd backend
npm install
```

Create `backend/.env`:

```env
PORT=5000
MONGO_URI=mongodb://localhost:27017/signal
JWT_SECRET=replace-with-a-long-random-secret
MESSAGE_KEY=replace-with-a-long-random-key
CORS_ORIGIN=http://localhost
```

Then:

```bash
npm start
```

MongoDB must already be running. On first boot the server seeds the admin account and creates `.message-key` if you did not set `MESSAGE_KEY`.

### Frontend

```bash
cd frontend
flutter pub get
flutter run
```

Point the client at your server by setting the API base URL in `lib/services/api_service.dart`.

### Android

```bash
cd frontend
flutter create --platforms=android .
# copy android-icons/mipmap-* into android/app/src/main/res/
flutter build apk --release
```

The release APK is written to `build/app/outputs/flutter-apk/app-release.apk`.  
The Android build needs SDK platform 34 installed.

---

## Configuration notes

- Change the seeded admin password before any real deployment.
- Do not commit `.env`, `.message-key`, or `uploads/`.
- For an intranet, bind the server to the internal interface and restrict `CORS_ORIGIN`.
- Back up `.message-key`. Without it, stored messages cannot be decrypted.

---

## License

Private project. Add a license here if you intend to share it.
