/**
 * Script kiểm tra Backend setup cho Virtual Try-On
 * Chạy: node check_backend_setup.js
 */

const fs = require('fs').promises;
const path = require('path');
const { spawn } = require('child_process');

const REQUIRED_FILES = [
  'api/routes/virtualTryOn.js',
  'virtual_tryon.py',
];

const REQUIRED_PACKAGES = [
  'express',
  'multer',
  'node-fetch',
];

async function checkFile(filePath) {
  try {
    await fs.access(filePath);
    console.log(`✓ ${filePath}`);
    return true;
  } catch {
    console.log(`✗ ${filePath} NOT FOUND`);
    return false;
  }
}

async function checkPythonModule(moduleName) {
  return new Promise((resolve) => {
    const python = spawn('python', ['-c', `import ${moduleName}`]);
    
    python.on('close', (code) => {
      if (code === 0) {
        console.log(`✓ Python module: ${moduleName}`);
        resolve(true);
      } else {
        console.log(`✗ Python module: ${moduleName} NOT INSTALLED`);
        resolve(false);
      }
    });
    
    python.on('error', () => {
      console.log(`✗ Cannot run Python`);
      resolve(false);
    });
  });
}

async function checkNodePackage(packageName) {
  try {
    require.resolve(packageName);
    console.log(`✓ Node package: ${packageName}`);
    return true;
  } catch {
    console.log(`✗ Node package: ${packageName} NOT INSTALLED`);
    return false;
  }
}

async function checkUploadsDir() {
  const uploadsDir = path.join(__dirname, 'Uploads/virtual-tryon');
  try {
    await fs.mkdir(uploadsDir, { recursive: true });
    console.log(`✓ Uploads directory: ${uploadsDir}`);
    return true;
  } catch (error) {
    console.log(`✗ Cannot create uploads directory: ${error.message}`);
    return false;
  }
}

async function main() {
  console.log('='.repeat(60));
  console.log('KIỂM TRA BACKEND SETUP CHO VIRTUAL TRY-ON');
  console.log('='.repeat(60));
  
  const results = [];
  
  console.log('\n1. Required Files:');
  for (const file of REQUIRED_FILES) {
    results.push(await checkFile(file));
  }
  
  console.log('\n2. Node Packages:');
  for (const pkg of REQUIRED_PACKAGES) {
    results.push(await checkNodePackage(pkg));
  }
  
  console.log('\n3. Python Modules:');
  results.push(await checkPythonModule('gradio_client'));
  results.push(await checkPythonModule('PIL'));
  
  console.log('\n4. Directories:');
  results.push(await checkUploadsDir());
  
  console.log('\n' + '='.repeat(60));
  if (results.every(r => r)) {
    console.log('✓ TẤT CẢ KIỂM TRA ĐỀU THÀNH CÔNG!');
    console.log('✓ Backend đã sẵn sàng cho Virtual Try-On');
    process.exit(0);
  } else {
    console.log('✗ MỘT SỐ KIỂM TRA THẤT BẠI');
    console.log('\nHướng dẫn fix:');
    console.log('- Files thiếu: Copy từ code được cung cấp');
    console.log('- Node packages: npm install');
    console.log('- Python modules: pip install -r requirements.txt --break-system-packages');
    process.exit(1);
  }
}

main().catch(console.error);