#!/usr/bin/env node

/**
 * VIRTUAL TRY-ON FIX CHECKER
 * Kiểm tra xem fix đã hoàn thành chưa
 * 
 * Chạy: node check-fix.js
 */

const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

console.log('🔍 VIRTUAL TRY-ON FIX CHECKER\n');
console.log('═══════════════════════════════════════════════\n');

let allGood = true;
const issues = [];

// Check 1: Axios đã cài chưa?
console.log('📦 Check 1: Kiểm tra axios...');
try {
  const packageJson = JSON.parse(fs.readFileSync('package.json', 'utf8'));
  const hasAxios = packageJson.dependencies?.axios || packageJson.devDependencies?.axios;
  
  if (hasAxios) {
    console.log('  ✅ axios đã được cài đặt:', hasAxios);
  } else {
    console.log('  ❌ axios CHƯA được cài đặt!');
    issues.push('Cài axios: npm install axios');
    allGood = false;
  }
} catch (err) {
  console.log('  ⚠️  Không tìm thấy package.json');
  console.log('     Bạn đang ở đúng thư mục backend chưa?');
  allGood = false;
}

console.log('');

// Check 2: File virtualTryOn.js có axios import không?
console.log('📝 Check 2: Kiểm tra virtualTryOn.js...');
const vtonPath = 'api/routes/virtualTryOn.js';

if (fs.existsSync(vtonPath)) {
  const content = fs.readFileSync(vtonPath, 'utf8');
  
  // Check axios import
  const hasAxiosImport = content.includes("require('axios')") || content.includes('import axios');
  if (hasAxiosImport) {
    console.log('  ✅ File có import axios');
  } else {
    console.log('  ❌ File CHƯA import axios!');
    issues.push('Cập nhật file api/routes/virtualTryOn.js');
    allGood = false;
  }
  
  // Check garmentImageUrl handling
  const hasUrlHandling = content.includes('garmentImageUrl') && content.includes('axios({');
  if (hasUrlHandling) {
    console.log('  ✅ File có xử lý download từ URL');
  } else {
    console.log('  ❌ File CHƯA có logic download từ URL!');
    issues.push('File virtualTryOn.js chưa được update đầy đủ');
    allGood = false;
  }
  
  // Check relaxed validation
  const hasRelaxedValidation = content.includes('allowedMimes') || content.includes('RELAXED');
  if (hasRelaxedValidation) {
    console.log('  ✅ File có validation mới');
  } else {
    console.log('  ⚠️  File có thể chưa có validation mới');
  }
  
} else {
  console.log('  ❌ Không tìm thấy file:', vtonPath);
  issues.push('Tạo file api/routes/virtualTryOn.js');
  allGood = false;
}

console.log('');

// Check 3: Frontend VirtualTryOn.jsx
console.log('🎨 Check 3: Kiểm tra frontend (nếu có)...');
const frontendPaths = [
  '../frontend/src/components/VirtualTryOn/VirtualTryOn.jsx',
  'frontend/src/components/VirtualTryOn/VirtualTryOn.jsx',
  'src/components/VirtualTryOn/VirtualTryOn.jsx'
];

let frontendFound = false;
for (const frontendPath of frontendPaths) {
  if (fs.existsSync(frontendPath)) {
    frontendFound = true;
    const content = fs.readFileSync(frontendPath, 'utf8');
    
    // Check gửi URL thay vì file
    const sendsUrl = content.includes('garmentImageUrl') && content.includes("append('garmentImageUrl'");
    if (sendsUrl) {
      console.log('  ✅ Frontend gửi URL (đúng)');
    } else {
      console.log('  ❌ Frontend CHƯA gửi URL!');
      console.log('     Vẫn đang convert blob → file (sai)');
      issues.push('Cập nhật file VirtualTryOn.jsx trong frontend');
      allGood = false;
    }
    
    // Check không convert blob
    const hasConvert = content.includes('new File([blob]') || content.includes('setGarmentImage(file)');
    if (hasConvert) {
      console.log('  ⚠️  Frontend vẫn có logic convert blob (nên xóa)');
    } else {
      console.log('  ✅ Frontend không convert blob');
    }
    
    break;
  }
}

if (!frontendFound) {
  console.log('  ⚠️  Không tìm thấy frontend files');
  console.log('     (Bỏ qua nếu chạy từ thư mục backend)');
}

console.log('');

// Check 4: Server có chạy không?
console.log('🚀 Check 4: Kiểm tra server...');
try {
  const response = require('http').get('http://localhost:5000/api/health', (res) => {
    if (res.statusCode === 200) {
      console.log('  ✅ Backend server đang chạy');
    } else {
      console.log('  ⚠️  Backend server trả về status:', res.statusCode);
    }
  });
  
  response.on('error', () => {
    console.log('  ⚠️  Backend server KHÔNG chạy');
    console.log('     Khởi động: npm start');
  });
  
  setTimeout(() => response.destroy(), 1000);
} catch (err) {
  console.log('  ⚠️  Không thể kiểm tra server');
}

console.log('');

// Check 5: Thư mục uploads
console.log('📁 Check 5: Kiểm tra thư mục uploads...');
const uploadsDir = 'Uploads/virtual-tryon';
if (fs.existsSync(uploadsDir)) {
  console.log('  ✅ Thư mục uploads tồn tại');
  
  // Check permissions
  try {
    fs.accessSync(uploadsDir, fs.constants.W_OK);
    console.log('  ✅ Có quyền ghi vào thư mục');
  } catch (err) {
    console.log('  ❌ KHÔNG có quyền ghi vào thư mục!');
    issues.push('Cấp quyền ghi cho thư mục: chmod -R 755 Uploads');
    allGood = false;
  }
} else {
  console.log('  ⚠️  Thư mục sẽ tự động tạo khi chạy');
}

console.log('');

// Summary
console.log('═══════════════════════════════════════════════');
if (allGood && issues.length === 0) {
  console.log('✅ TẤT CẢ ĐỀU OK!');
  console.log('\n🎯 Bạn có thể test ngay:');
  console.log('   1. Khởi động server: npm start');
  console.log('   2. Vào trang sản phẩm');
  console.log('   3. Click "Thử đồ Online"');
  console.log('   4. Upload ảnh và test!');
} else {
  console.log('⚠️  CÓ VẤN ĐỀ CẦN FIX:\n');
  issues.forEach((issue, index) => {
    console.log(`   ${index + 1}. ${issue}`);
  });
  
  console.log('\n📖 Xem hướng dẫn chi tiết:');
  console.log('   - QUICK-FIX.md (hướng dẫn nhanh)');
  console.log('   - FIX-LOI-500-GUIDE.md (chi tiết)');
}

console.log('═══════════════════════════════════════════════\n');

process.exit(allGood ? 0 : 1);