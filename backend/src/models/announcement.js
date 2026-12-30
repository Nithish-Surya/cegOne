const mongoose = require('mongoose');

const announcementSchema = new mongoose.Schema({
  description: {
    type: String,
    required: true,
    trim: true,
    maxlength: 5000,
  },
  pdf: {
    type: Buffer,
    required: true,
  },
  pdfFilename: {
    type: String,
    required: true,
  },
  pdfContentType: {
    type: String,
    required: true,
    default: 'application/pdf',
  },
  createdAt: {
    type: Date,
    default: Date.now,
  },
});

module.exports = mongoose.model('Announcement', announcementSchema);
