const express = require('express');
const router = express.Router();
const multer = require('multer');
const path = require('path');
const fs = require('fs').promises;
const { spawn } = require('child_process');

// Cấu hình multer
const storage = multer.diskStorage({
  destination: async (req, file, cb) => {
    const uploadDir = path.join(__dirname, '../../Uploads/virtual-tryon');
    try {
      await fs.mkdir(uploadDir, { recursive: true });
      cb(null, uploadDir);
    } catch (error) {
      cb(error);
    }
  },
  filename: (req, file, cb) => {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    const fieldPrefix = file.fieldname === 'personImage' ? 'personImage' : 'garment';
    cb(null, `${fieldPrefix}-${uniqueSuffix}${path.extname(file.originalname)}`);
  }
});

const upload = multer({
  storage: storage,
  limits: { fileSize: 10 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const allowedTypes = /jpeg|jpg|png|webp/;
    const extname = allowedTypes.test(path.extname(file.originalname).toLowerCase());
    const mimetype = allowedTypes.test(file.mimetype);
    if (mimetype && extname) {
      return cb(null, true);
    }
    cb(new Error('Only image files are allowed!'));
  }
});

async function cleanupFiles(files) {
  for (const file of files) {
    try {
      if (file && await fs.access(file).then(() => true).catch(() => false)) {
        await fs.unlink(file);
        console.log(`[Cleanup] Deleted: ${file}`);
      }
    } catch (error) {
      console.error(`[Cleanup] Error deleting ${file}:`, error.message);
    }
  }
}

async function downloadImage(url, filepath) {
  const fetch = (await import('node-fetch')).default;
  const response = await fetch(url);
  if (!response.ok) throw new Error(`Failed to download: ${response.statusText}`);
  const buffer = await response.buffer();
  await fs.writeFile(filepath, buffer);
  return filepath;
}

async function copyResultImage(tempPath) {
  /**
   * Copy ảnh kết quả từ temp folder sang thư mục public
   * Return: URL tương đối để frontend có thể truy cập
   */
  try {
    // Check if file exists
    const exists = await fs.access(tempPath).then(() => true).catch(() => false);
    if (!exists) {
      console.log(`[CopyResult] File not found: ${tempPath}`);
      return null;
    }

    // Create results directory
    const resultsDir = path.join(__dirname, '../../Uploads/virtual-tryon-results');
    await fs.mkdir(resultsDir, { recursive: true });

    // Generate unique filename
    const timestamp = Date.now();
    const ext = path.extname(tempPath) || '.png';
    const newFilename = `result-${timestamp}${ext}`;
    const newPath = path.join(resultsDir, newFilename);

    // Copy file
    await fs.copyFile(tempPath, newPath);
    console.log(`[CopyResult] Copied: ${tempPath} -> ${newPath}`);

    // Return relative URL
    const relativeUrl = `/uploads/virtual-tryon-results/${newFilename}`;
    console.log(`[CopyResult] URL: ${relativeUrl}`);
    
    return relativeUrl;
  } catch (error) {
    console.error(`[CopyResult] Error: ${error.message}`);
    return null;
  }
}

// Route: POST /api/virtual-tryon/try-on
router.post('/try-on', upload.fields([
  { name: 'personImage', maxCount: 1 }
]), async (req, res) => {
  let personImagePath = null;
  let garmentImagePath = null;

  try {
    console.log('\n[Virtual Try-On] New request received');
    console.log('[Request] Body:', req.body);
    console.log('[Request] Files:', req.files);

    // Validate personImage
    if (!req.files || !req.files.personImage) {
      return res.status(400).json({
        success: false,
        message: 'Vui lòng upload ảnh của bạn'
      });
    }

    personImagePath = req.files.personImage[0].path;
    console.log('[Virtual Try-On] Person image saved:', personImagePath);

    // Xử lý garment image
    if (req.body.garmentImageUrl) {
      const uploadDir = path.join(__dirname, '../../Uploads/virtual-tryon');
      const garmentFilename = `garment-${Date.now()}-${Math.round(Math.random() * 1E9)}.jpg`;
      garmentImagePath = path.join(uploadDir, garmentFilename);
      
      const incomingUrl = req.body.garmentImageUrl;
      console.log('[Virtual Try-On] Processing garment URL:', incomingUrl);

      // KIỂM TRA: Nếu URL chứa 10.0.2.2 hoặc localhost -> Đây là file nằm trên chính server này
      if (incomingUrl.includes('10.0.2.2') || incomingUrl.includes('localhost') || incomingUrl.includes('127.0.0.1')) {
        try {
          // 1. Trích xuất tên file từ URL (ví dụ: lấy 'ao-thun.jpg' từ URL)
          const filename = path.basename(incomingUrl);
          
          // 2. Tìm đường dẫn gốc của file trên ổ cứng
          // Giả sử ảnh gốc nằm trong folder Uploads (bên ngoài folder virtual-tryon)
          // Bạn có thể cần điều chỉnh '../Uploads' tùy vào cấu trúc thư mục thật
          const localSourcePath = path.join(__dirname, '../../Uploads', filename);
          
          console.log('[Virtual Try-On] Detected local file. Copying from:', localSourcePath);
          
          // 3. Copy file trực tiếp (Nhanh hơn và không cần mạng)
          await fs.copyFile(localSourcePath, garmentImagePath);
          console.log('[Virtual Try-On] Local file copied successfully.');
          
        } catch (copyError) {
          console.error('[Virtual Try-On] Copy local file failed, trying download fallback...', copyError.message);
          // Nếu copy thất bại (do sai đường dẫn), thử download như cũ nhưng đổi IP
          const fixUrl = incomingUrl.replace('10.0.2.2', 'localhost');
          await downloadImage(fixUrl, garmentImagePath);
        }
      } else {
        // Nếu là URL từ internet (ví dụ cloudinary, imgur...), download bình thường
        await downloadImage(incomingUrl, garmentImagePath);
      }
    } else {
      return res.status(400).json({
        success: false,
        message: 'Thiếu thông tin ảnh sản phẩm'
      });
    }

    // Gọi Python script
    const pythonScript = path.join(__dirname, '../../virtual_tryon.py');
    console.log('[Virtual Try-On] Calling Python script:', pythonScript);
    console.log('[Virtual Try-On] Using Python: python');

    const pythonProcess = spawn('python', [
      pythonScript,
      personImagePath,
      garmentImagePath
    ], {
      encoding: 'utf-8'
    });

    let stdoutData = '';
    let stderrData = '';

    pythonProcess.stdout.on('data', (data) => {
      const output = data.toString('utf-8');
      stdoutData += output;
      console.log('[Virtual Try-On] Python stdout:', output.trim());
    });

    pythonProcess.stderr.on('data', (data) => {
      const output = data.toString('utf-8');
      stderrData += output;
      console.log('[Virtual Try-On] Python stderr:', output.trim());
    });

    pythonProcess.on('close', async (code) => {
      console.log(`[Virtual Try-On] Python process exited with code ${code}`);

      // Cleanup temp files
      await cleanupFiles([personImagePath, garmentImagePath]);

      if (code !== 0) {
        console.error('[Virtual Try-On] Python error:', stderrData);
        return res.status(500).json({
          success: false,
          message: 'Lỗi khi xử lý ảnh. Vui lòng thử lại.',
          error: stderrData || 'Python script failed'
        });
      }

      try {
        // Parse JSON từ stdout
        const jsonLines = stdoutData.split('\n').filter(line => {
          const trimmed = line.trim();
          return trimmed.startsWith('{') && trimmed.endsWith('}');
        });

        if (jsonLines.length === 0) {
          throw new Error('No JSON output from Python script');
        }

        const result = JSON.parse(jsonLines[jsonLines.length - 1]);
        console.log('[Virtual Try-On] Result:', result);

        if (result.success) {
          // CRITICAL FIX: Copy result image từ temp sang public folder
          let finalImageUrl = result.result_image;
          
          // FIX: Handle result_image là object (từ OOTDiffusion)
          if (finalImageUrl && typeof finalImageUrl === 'object') {
            // Extract path from object: {image: "path", caption: null}
            finalImageUrl = finalImageUrl.image || finalImageUrl.path || finalImageUrl.url;
            console.log('[Virtual Try-On] Extracted image path from object:', finalImageUrl);
          }
          
          // Nếu là path local (temp folder)
          if (finalImageUrl && typeof finalImageUrl === 'string' && !finalImageUrl.startsWith('http')) {
            const copiedUrl = await copyResultImage(finalImageUrl);
            if (copiedUrl) {
              finalImageUrl = copiedUrl;
              console.log('[Virtual Try-On] Using copied image URL:', finalImageUrl);
            }
          }

          res.json({
            success: true,
            resultImage: finalImageUrl,
            message: 'Thử đồ thành công!',
            apiUsed: result.api_used
          });
        } else {
          res.status(500).json({
            success: false,
            message: result.message || 'Lỗi khi thử đồ',
            error: result.error
          });
        }
      } catch (parseError) {
        console.error('[Virtual Try-On] Parse error:', parseError);
        console.log('[Virtual Try-On] Stdout:', stdoutData);
        res.status(500).json({
          success: false,
          message: 'Lỗi khi xử lý kết quả',
          error: parseError.message
        });
      }
    });

    pythonProcess.on('error', async (error) => {
      console.error('[Virtual Try-On] Spawn error:', error);
      await cleanupFiles([personImagePath, garmentImagePath]);
      
      res.status(500).json({
        success: false,
        message: 'Không thể chạy Python script',
        error: error.message
      });
    });

  } catch (error) {
    console.error('[Virtual Try-On] Error:', error);
    await cleanupFiles([personImagePath, garmentImagePath]);
    
    res.status(500).json({
      success: false,
      message: 'Lỗi server',
      error: error.message
    });
  }
});

// Route: GET /api/virtual-tryon/health
router.get('/health', (req, res) => {
  res.json({
    success: true,
    message: 'Virtual Try-On API is running',
    timestamp: new Date().toISOString()
  });
});

module.exports = router;