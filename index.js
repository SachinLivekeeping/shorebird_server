const express = require('express');
const multer = require('multer');
const cors = require('cors');
const path = require('path');
const fs = require('fs').promises;

const app = express();
app.use((req, res, next) => {
  console.log(`Incoming Request: ${req.method} ${req.url}`);
  console.log('Headers:', req.headers);
  console.log('Body:', req.body); // Requires body-parser middleware for POST/PUT requests
  next(); // Pass control to the next middleware or route handler
});

app.use(cors());                     // allow any origin (adjust in prod)
app.use(express.json());

const PORT = 8000;

// -------------------------------------------------
// Multer config – store files in ./uploads/<appId>/<releaseId>/
const storage = multer.diskStorage({
  destination: async (req, file, cb) => {
    const { appId, releaseId } = req.params;
    const dir = path.join(__dirname, 'uploads', appId, releaseId);
    await fs.mkdir(dir, { recursive: true });
    cb(null, dir);
  },
  filename: (req, file, cb) => {
    // keep original name (you can sanitize if needed)
    cb(null, file.originalname);
  },
});
const upload = multer({ storage });

// -------------------------------------------------
// POST /apps/:appId/releases/:releaseId/artifacts
app.post(
  '/apps/:appId/releases/:releaseId/artifacts',
  upload.array('file'),               // "files" is the field name
  async (req, res) => {
    try {
      console.log(req);
      const { appId, releaseId } = req.params;
      const uploaded = req.files.map(f => f.originalname);

      res.json({
        appId,
        releaseId,
        uploadedArtifacts: uploaded,
        message: `${uploaded.length} file(s) stored`,
      });
      console.log(`Uploaded ${uploaded.length} file(s) for app ${appId}, release ${releaseId}`);
    } catch (err) {
      console.error(err);
      res.status(500).json({ error: err.message });
    }
  }
);

app.post(
  '/apps/:appId/patches/:releaseId/artifacts',
  upload.array('file'),               // "files" is the field name
  async (req, res) => {
    try {
      console.log(req);
      const { appId, releaseId } = req.params;
      const uploaded = req.files.map(f => f.originalname);

      res.json({
        appId,
        releaseId,
        uploadedArtifacts: uploaded,
        message: `${uploaded.length} file(s) stored`,
      });
      console.log(`Uploaded ${uploaded.length} file(s) for app ${appId}, release ${releaseId}`);
    } catch (err) {
      console.error(err);
      res.status(500).json({ error: err.message });
    }
  }
);

app.listen(PORT, () => {
  console.log(`Server running at http://localhost:${PORT}`);
});
