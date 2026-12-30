require('dotenv').config();

const path = require('node:path');
const bcrypt = require('bcryptjs');
const cors = require('cors');
const express = require('express');
const { rateLimit } = require('express-rate-limit');
const jwt = require('jsonwebtoken');
const multer = require('multer');
const mongoose = require('mongoose');
const Admin = require('./models/admin');
const Announcement = require('./models/announcement');

const port = Number(process.env.PORT || 3000);
const maxPdfSizeBytes = 10 * 1024 * 1024;
const pdfSignature = Buffer.from('%PDF-');
const allowedOrigins = new Set(
  (process.env.ALLOWED_ORIGINS || '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
);

if (!process.env.MONGODB_URI) {
  throw new Error('MONGODB_URI must be configured.');
}
if (
  !process.env.JWT_SECRET ||
  process.env.JWT_SECRET.length < 32 ||
  process.env.JWT_SECRET.startsWith('replace-with-')
) {
  throw new Error('JWT_SECRET must be at least 32 characters long.');
}

function requireAdminSession(req, res, next) {
  const authorization = req.get('authorization') || '';
  const match = authorization.match(/^Bearer\s+(.+)$/i);
  if (!match) {
    return res.status(401).json({ error: 'Admin sign-in is required.' });
  }

  try {
    const session = jwt.verify(match[1], process.env.JWT_SECRET, {
      algorithms: ['HS256'],
    });
    if (typeof session !== 'object' || typeof session.sub !== 'string') {
      return res.status(401).json({ error: 'Invalid admin session.' });
    }
    req.adminId = session.sub;
    return next();
  } catch (error) {
    if (error instanceof jwt.JsonWebTokenError) {
      return res.status(401).json({ error: 'Admin session is invalid or expired.' });
    }
    return next(error);
  }
}

const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: maxPdfSizeBytes,
    files: 1,
    fields: 1,
    fieldSize: 20000,
  },
  fileFilter: (req, file, callback) => {
    const isPdfMimeType =
      file.mimetype === 'application/pdf' ||
      file.mimetype === 'application/octet-stream';
    const hasPdfExtension = path.extname(file.originalname).toLowerCase() === '.pdf';
    if (!isPdfMimeType || !hasPdfExtension) {
      return callback(new Error('Only PDF files are accepted.'));
    }
    return callback(null, true);
  },
});

const app = express();

app.use(express.json({ limit: '10kb' }));
app.use(
  cors({
    origin: (origin, callback) => {
      const isLocalDevelopmentOrigin =
        process.env.NODE_ENV !== 'production' &&
        /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/i.test(origin || '');
      callback(
        null,
        !origin || allowedOrigins.has(origin) || isLocalDevelopmentOrigin,
      );
    },
  }),
);

const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 10,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
});

app.get('/health', (req, res) => {
  res.json({ status: 'ok' });
});

app.post('/api/admin/login', loginLimiter, async (req, res, next) => {
  try {
    const username =
      typeof req.body.username === 'string'
        ? req.body.username.trim().toLowerCase()
        : '';
    const password = typeof req.body.password === 'string' ? req.body.password : '';
    if (!username || !password) {
      return res.status(400).json({ error: 'Username and password are required.' });
    }

    const admin = await Admin.findOne({ username }).select('+passwordHash');
    if (!admin || !(await bcrypt.compare(password, admin.passwordHash))) {
      return res.status(401).json({ error: 'Invalid username or password.' });
    }

    const token = jwt.sign(
      { username: admin.username },
      process.env.JWT_SECRET,
      { algorithm: 'HS256', subject: admin.id, expiresIn: '8h' },
    );
    return res.json({ token, username: admin.username });
  } catch (error) {
    return next(error);
  }
});

app.get('/api/announcements', async (req, res, next) => {
  try {
    const announcements = await Announcement.find()
      .select('description pdfFilename createdAt')
      .sort({ createdAt: -1 })
      .limit(100)
      .lean();
    return res.json(
      announcements.map((announcement) => ({
        id: announcement._id.toString(),
        description: announcement.description,
        pdfFilename: announcement.pdfFilename,
        createdAt: announcement.createdAt,
      })),
    );
  } catch (error) {
    return next(error);
  }
});

app.get('/api/announcements/:id/pdf', async (req, res, next) => {
  try {
    if (!mongoose.isValidObjectId(req.params.id)) {
      return res.status(404).json({ error: 'Announcement not found.' });
    }
    const announcement = await Announcement.findById(req.params.id).select('pdf');
    if (!announcement) {
      return res.status(404).json({ error: 'Announcement not found.' });
    }

    return res
      .type('application/pdf')
      .set('Content-Disposition', 'inline')
      .send(announcement.pdf);
  } catch (error) {
    return next(error);
  }
});

app.delete('/api/announcements/:id', requireAdminSession, async (req, res, next) => {
  try {
    if (!mongoose.isValidObjectId(req.params.id)) {
      return res.status(404).json({ error: 'Announcement not found.' });
    }
    const announcement = await Announcement.findByIdAndDelete(req.params.id);
    if (!announcement) {
      return res.status(404).json({ error: 'Announcement not found.' });
    }
    return res.status(204).end();
  } catch (error) {
    return next(error);
  }
});

app.post(
  '/api/announcements',
  requireAdminSession,
  upload.single('pdf'),
  async (req, res, next) => {
    try {
      const description =
        typeof req.body.description === 'string' ? req.body.description.trim() : '';
      if (!description) {
        return res.status(400).json({ error: 'Description is required.' });
      }
      if (!req.file) {
        return res.status(400).json({ error: 'A PDF file is required.' });
      }
      if (
        req.file.buffer.length < pdfSignature.length ||
        !req.file.buffer.subarray(0, pdfSignature.length).equals(pdfSignature)
      ) {
        return res.status(400).json({ error: 'The uploaded file is not a valid PDF.' });
      }

      const announcement = await Announcement.create({
        description,
        pdf: req.file.buffer,
        pdfFilename: path.basename(req.file.originalname),
        pdfContentType: 'application/pdf',
      });
      return res.status(201).json({
        id: announcement.id,
        description: announcement.description,
        pdfFilename: announcement.pdfFilename,
        createdAt: announcement.createdAt,
      });
    } catch (error) {
      return next(error);
    }
  },
);

app.use((error, req, res, next) => {
  if (error instanceof multer.MulterError) {
    const status = error.code === 'LIMIT_FILE_SIZE' ? 413 : 400;
    const message =
      error.code === 'LIMIT_FILE_SIZE'
        ? 'PDF must be 10 MB or smaller.'
        : error.message;
    return res.status(status).json({ error: message });
  }
  if (error.message === 'Only PDF files are accepted.') {
    return res.status(400).json({ error: error.message });
  }

  console.error('Request failed:', error);
  return res.status(500).json({ error: 'The request could not be completed.' });
});

mongoose
  .connect(process.env.MONGODB_URI)
  .then(() => {
    app.listen(port, () => {
      console.log(`Announcements API listening on port ${port}`);
    });
  })
  .catch((error) => {
    console.error('Could not connect to MongoDB:', error);
    process.exitCode = 1;
  });
