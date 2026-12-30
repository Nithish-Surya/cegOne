require('dotenv').config();

const bcrypt = require('bcryptjs');
const mongoose = require('mongoose');
const Admin = require('../src/models/admin');

async function promptHidden(prompt) {
  const input = process.stdin;
  if (!input.isTTY || typeof input.setRawMode !== 'function') {
    throw new Error('Run this command in an interactive terminal.');
  }

  process.stdout.write(prompt);
  input.setRawMode(true);
  input.resume();

  return new Promise((resolve, reject) => {
    let value = '';
    const cleanup = () => {
      input.setRawMode(false);
      input.pause();
      input.removeListener('data', onData);
      process.stdout.write('\n');
    };
    const onData = (chunk) => {
      const key = chunk.toString('utf8');
      if (key === '\u0003') {
        cleanup();
        reject(new Error('Admin creation cancelled.'));
      } else if (key === '\r' || key === '\n') {
        cleanup();
        resolve(value);
      } else if (key === '\u007f' || key === '\b') {
        value = value.slice(0, -1);
      } else {
        for (const character of key) {
          if (character >= ' ') value += character;
        }
      }
    };
    input.on('data', onData);
  });
}

async function main() {
  if (!process.env.MONGODB_URI) {
    throw new Error('MONGODB_URI must be configured.');
  }

  const username = (process.argv[2] || '').trim().toLowerCase();
  if (!/^[a-z0-9._-]{3,64}$/.test(username)) {
    throw new Error('Usage: npm run create-admin -- <username> (3-64 letters, numbers, dots, underscores, or hyphens).');
  }

  const password = await promptHidden('Password (12 characters minimum): ');
  const confirmation = await promptHidden('Confirm password: ');
  if (password.length < 12) {
    throw new Error('Password must be at least 12 characters long.');
  }
  if (password !== confirmation) {
    throw new Error('Passwords do not match.');
  }

  await mongoose.connect(process.env.MONGODB_URI);
  const passwordHash = await bcrypt.hash(password, 12);
  await Admin.create({ username, passwordHash });
  console.log(`Admin account "${username}" created.`);
}

main()
  .catch((error) => {
    console.error(error.message);
    process.exitCode = 1;
  })
  .finally(async () => {
    if (mongoose.connection.readyState !== 0) {
      await mongoose.disconnect();
    }
  });
