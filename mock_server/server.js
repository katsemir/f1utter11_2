require('dotenv').config();

const express = require('express');
const cors = require('cors');
const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');
const { nanoid } = require('nanoid');

const app = express();
app.use(cors());
app.use(express.json());

const PORT = process.env.PORT || 3000;
const ACCESS_SECRET = process.env.JWT_ACCESS_SECRET || 'super_access_secret';
const REFRESH_SECRET = process.env.JWT_REFRESH_SECRET || 'super_refresh_secret';
const ACCESS_TOKEN_EXPIRES_IN = process.env.ACCESS_TOKEN_EXPIRES_IN || '60s';
const REFRESH_TOKEN_EXPIRES_IN = process.env.REFRESH_TOKEN_EXPIRES_IN || '7d';

const users = new Map();
const refreshTokens = new Map();

(async () => {
  const passwordHash = await bcrypt.hash('password123', 10);
  const id = nanoid();
  users.set('demo@example.com', {
    id,
    email: 'demo@example.com',
    name: 'Demo User',
    passwordHash,
  });
})();

function generateAccessToken(user) {
  return jwt.sign(
    { sub: user.id, email: user.email, name: user.name },
    ACCESS_SECRET,
    { expiresIn: ACCESS_TOKEN_EXPIRES_IN },
  );
}

function generateRefreshToken(user) {
  const token = jwt.sign(
    { sub: user.id, email: user.email, type: 'refresh' },
    REFRESH_SECRET,
    { expiresIn: REFRESH_TOKEN_EXPIRES_IN },
  );
  refreshTokens.set(token, user.email);
  return token;
}

function authMiddleware(req, res, next) {
  const authHeader = req.headers.authorization || '';
  const token = authHeader.replace('Bearer ', '');

  if (!token) {
    return res.status(401).json({ message: 'Missing access token' });
  }

  try {
    const payload = jwt.verify(token, ACCESS_SECRET);
    const user = [...users.values()].find((item) => item.id === payload.sub);

    if (!user) {
      return res.status(401).json({ message: 'User not found' });
    }

    req.user = user;
    return next();
  } catch (error) {
    return res.status(401).json({ message: 'Invalid or expired access token' });
  }
}

app.post('/register', async (req, res) => {
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({ message: 'Email and password are required' });
  }

  if (String(password).length < 8) {
    return res.status(400).json({ message: 'Password must be at least 8 characters' });
  }

  if (users.has(email)) {
    return res.status(409).json({ message: 'User already exists' });
  }

  const passwordHash = await bcrypt.hash(password, 10);
  const user = {
    id: nanoid(),
    email,
    name: email.split('@')[0],
    passwordHash,
  };

  users.set(email, user);

  return res.status(201).json({
    accessToken: generateAccessToken(user),
    refreshToken: generateRefreshToken(user),
  });
});

app.post('/login', async (req, res) => {
  const { email, password } = req.body;
  const user = users.get(email);

  if (!user) {
    return res.status(401).json({ message: 'Invalid credentials' });
  }

  const matches = await bcrypt.compare(password, user.passwordHash);
  if (!matches) {
    return res.status(401).json({ message: 'Invalid credentials' });
  }

  return res.json({
    accessToken: generateAccessToken(user),
    refreshToken: generateRefreshToken(user),
  });
});

app.post('/refresh', (req, res) => {
  const { refreshToken } = req.body;
  if (!refreshToken) {
    return res.status(400).json({ message: 'Refresh token is required' });
  }

  if (!refreshTokens.has(refreshToken)) {
    return res.status(401).json({ message: 'Refresh token revoked' });
  }

  try {
    const payload = jwt.verify(refreshToken, REFRESH_SECRET);
    const user = users.get(payload.email);

    if (!user) {
      return res.status(401).json({ message: 'User not found' });
    }

    refreshTokens.delete(refreshToken);
    return res.json({
      accessToken: generateAccessToken(user),
      refreshToken: generateRefreshToken(user),
    });
  } catch (error) {
    refreshTokens.delete(refreshToken);
    return res.status(401).json({ message: 'Refresh token expired' });
  }
});

app.get('/user', authMiddleware, (req, res) => {
  const { id, email, name } = req.user;
  return res.json({ id, email, name });
});

app.put('/user', authMiddleware, (req, res) => {
  const { name } = req.body;
  req.user.name = name || req.user.name;
  users.set(req.user.email, req.user);
  const { id, email } = req.user;
  return res.json({ id, email, name: req.user.name });
});

app.post('/user/change-password', authMiddleware, async (req, res) => {
  const { oldPassword, newPassword } = req.body;
  if (!oldPassword || !newPassword) {
    return res.status(400).json({ message: 'Both passwords are required' });
  }

  if (String(newPassword).length < 8) {
    return res.status(400).json({ message: 'New password must be at least 8 characters' });
  }

  const matches = await bcrypt.compare(oldPassword, req.user.passwordHash);
  if (!matches) {
    return res.status(400).json({ message: 'Old password is incorrect' });
  }

  req.user.passwordHash = await bcrypt.hash(newPassword, 10);
  users.set(req.user.email, req.user);

  return res.json({ message: 'Password changed successfully' });
});

app.post('/logout', (req, res) => {
  const { refreshToken } = req.body;
  if (refreshToken) {
    refreshTokens.delete(refreshToken);
  }
  return res.json({ message: 'Logged out' });
});

app.listen(PORT, () => {
  console.log(`Mock auth server started on http://localhost:${PORT}`);
});
