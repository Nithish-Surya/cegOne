# CEG ONE

Flutter app with an Express/MongoDB API for posting announcements.

## Run the announcements API

1. Start MongoDB, then open `backend/`.
2. Run `npm install`.
3. Copy `.env.example` to `.env`, set `MONGODB_URI`, and set `JWT_SECRET` to a
   random secret of at least 32 characters. Generate one with
   `node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"`.
4. Create an admin account with `npm run create-admin -- staffname`. The
   command securely prompts for a password (minimum 12 characters) and stores
   only its hash in MongoDB. Repeat this command for each admin; there is no
   public sign-up.
5. Run `npm start`.

When upgrading an existing `.env`, remove `ADMIN_API_TOKEN` and add
`JWT_SECRET`; keep the existing MongoDB URI and port.

The API listens on port 3000 by default. `GET /health` checks availability.
Admins sign in with `POST /api/admin/login`; the API issues an 8-hour session.
`POST /api/announcements` accepts multipart fields `description` and `pdf`;
uploads and `DELETE /api/announcements/:id` require that admin session. Delete
operations are confirmed in the app. PDFs are validated and stored with their
descriptions in the MongoDB `announcements` collection, with a 10 MB limit.
`GET /api/announcements` lists the latest 100 announcements, and
`GET /api/announcements/:id/pdf` serves an announcement PDF.
For production web clients, set `ALLOWED_ORIGINS` to the exact comma-separated
web origins. Localhost origins are permitted automatically outside production;
native Android requests do not use CORS.

## Run the Flutter app

The Announcements page lists saved descriptions and provides a button to open
each PDF. Tap the admin icon to sign in; admins can publish and delete entries.
Publishing returns to the refreshed announcements list. The session remains
in memory for the current app session and expires after eight hours.

By default, a browser connects to the API at `http://localhost:3000`, while
the Android emulator uses `http://10.0.2.2:3000`. Override this for a deployed
API (use HTTPS) with:

```text
flutter run --dart-define=API_BASE_URL=https://your-api.example.com
```

For a physical Android device, set `API_BASE_URL` to the development machine's
LAN address, such as `http://192.168.1.10:3000`. The debug Android manifest
allows HTTP for local development; release builds should use HTTPS.
