# Iran Internal Messenger Backend (Secure)

## Setup

1. Install Node.js and MongoDB
2. `cd backend`
3. `npm install`
4. Make sure MongoDB is running on your internal server
5. Optionally set in .env: `CORS_ORIGIN=http://your-internal-ip` (recommended for security)
6. `npm start`

Server runs on http://localhost:5000 (or your internal IP)

Admin credentials (auto-seeded):
- Username: keyvan09120212280
- Password: @@@keyvanmedusa1376A@@@

## Security Features (for internal server)
- Helmet security headers
- Rate limiting on API
- Higher bcrypt rounds (12)
- Password min length 8
- Input validation on groups
- JWT auth
- CORS configurable (restrict to internal network)
- File size limit

**Recommendation**: Run behind reverse proxy with HTTPS (even internal) and firewall so only internal IPs can access.

## Features
- User login only (admin creates users)
- Private messages + Groups
- Real-time with Socket.io
- File upload (up to 50MB)
- Admin: create users, view all, export JSON (users+messages+groups)
- MongoDB

## API Endpoints
- POST /api/auth/login
- GET /api/auth/users
- GET/POST /api/messages/...
- POST /api/groups (create)
- GET /api/groups/my
- GET /api/groups/:id/messages
- Admin routes as before + groups in export
