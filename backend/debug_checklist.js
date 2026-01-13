/**
 * DEBUG CHECKLIST - VIRTUAL TRY-ON
 * 
 * Chạy script này để kiểm tra toàn bộ hệ thống
 * node debug_checklist.js
 */

const fs = require('fs').promises;
const path = require('path');
const { spawn } = require('child_process');

// ANSI Colors
const colors = {
  reset: '\x1b[0m',
  green: '\x1b[32m',
  red: '\x1b[31m',
  yellow: '\x1b[33m',
  blue: '\x1b[34m',
  cyan: '\x1b[36m',
};

function log(msg, color = 'reset') {
  console.log(`${colors[color]}${msg}${colors.reset}`);
}

function header(msg) {
  console.log('\n' + '='.repeat(60));
  log(msg, 'cyan');
  console.log('='.repeat(60));
}

async function checkFileExists(filePath, description) {
  try {
    await fs.access(filePath);
    log(`✓ ${description}`, 'green');
    return true;
  } catch {
    log(`✗ ${description} - NOT FOUND: ${filePath}`, 'red');
    return false;
  }
}

async function checkFileContent(filePath, searchStrings) {
  try {
    const content = await fs.readFile(filePath, 'utf-8');
    const missing = [];
    
    for (const str of searchStrings) {
      if (!content.includes(str)) {
        missing.push(str);
      }
    }
    
    if (missing.length === 0) {
      log(`✓ File content OK: ${path.basename(filePath)}`, 'green');
      return true;
    } else {
      log(`✗ Missing in ${path.basename(filePath)}:`, 'red');
      missing.forEach(m => log(`  - ${m}`, 'yellow'));
      return false;
    }
  } catch (error) {
    log(`✗ Cannot read ${filePath}: ${error.message}`, 'red');
    return false;
  }
}

function runCommand(command, args = []) {
  return new Promise((resolve) => {
    const proc = spawn(command, args);
    let output = '';
    
    proc.stdout.on('data', (data) => {
      output += data.toString();
    });
    
    proc.stderr.on('data', (data) => {
      output += data.toString();
    });
    
    proc.on('close', (code) => {
      resolve({ code, output });
    });
    
    proc.on('error', (error) => {
      resolve({ code: -1, output: error.message });
    });
  });
}

async function checkPython() {
  header('1. PYTHON ENVIRONMENT');
  
  // Check Python exists
  const pythonResult = await runCommand('python', ['--version']);
  if (pythonResult.code === 0) {
    log(`✓ Python installed: ${pythonResult.output.trim()}`, 'green');
  } else {
    log('✗ Python not found', 'red');
    log('  Install from: https://www.python.org/downloads/', 'yellow');
    return false;
  }
  
  // Check Python modules
  const modules = ['gradio_client', 'PIL', 'json', 'sys'];
  let allModulesOk = true;
  
  for (const module of modules) {
    const result = await runCommand('python', ['-c', `import ${module}`]);
    if (result.code === 0) {
      log(`✓ Python module: ${module}`, 'green');
    } else {
      log(`✗ Python module missing: ${module}`, 'red');
      allModulesOk = false;
    }
  }
  
  if (!allModulesOk) {
    log('\nFix: pip install -r requirements.txt --break-system-packages', 'yellow');
  }
  
  return allModulesOk;
}

async function checkBackendFiles() {
  header('2. BACKEND FILES');
  
  const checks = [
    {
      path: 'api/routes/virtualTryOn.js',
      desc: 'Backend Route',
      required: ['upload.fields', 'garmentImageUrl', 'spawn', 'python']
    },
    {
      path: 'virtual_tryon.py',
      desc: 'Python Script',
      required: ['gradio_client', 'handle_file', 'HF_TOKEN', 'json.dumps']
    },
    {
      path: 'package.json',
      desc: 'Package.json',
      required: ['express', 'multer']
    }
  ];
  
  let allOk = true;
  
  for (const check of checks) {
    const exists = await checkFileExists(check.path, check.desc);
    if (exists && check.required) {
      const contentOk = await checkFileContent(check.path, check.required);
      allOk = allOk && contentOk;
    } else {
      allOk = false;
    }
  }
  
  return allOk;
}

async function checkNodeModules() {
  header('3. NODE MODULES');
  
  const modules = ['express', 'multer', 'node-fetch'];
  let allOk = true;
  
  for (const module of modules) {
    try {
      require.resolve(module);
      log(`✓ Node module: ${module}`, 'green');
    } catch {
      log(`✗ Node module missing: ${module}`, 'red');
      allOk = false;
    }
  }
  
  if (!allOk) {
    log('\nFix: npm install', 'yellow');
  }
  
  return allOk;
}

async function checkDirectories() {
  header('4. DIRECTORIES');
  
  const dirs = [
    'Uploads/virtual-tryon',
    'api/routes',
  ];
  
  let allOk = true;
  
  for (const dir of dirs) {
    try {
      await fs.mkdir(dir, { recursive: true });
      log(`✓ Directory: ${dir}`, 'green');
    } catch (error) {
      log(`✗ Cannot create directory ${dir}: ${error.message}`, 'red');
      allOk = false;
    }
  }
  
  return allOk;
}

async function checkHuggingFaceToken() {
  header('5. HUGGING FACE TOKEN');
  
  try {
    const content = await fs.readFile('virtual_tryon.py', 'utf-8');
    const tokenMatch = content.match(/HF_TOKEN\s*=\s*["']([^"']+)["']/);
    
    if (tokenMatch && tokenMatch[1] !== 'your_token_here') {
      log(`✓ HF Token configured: ${tokenMatch[1].substring(0, 10)}...`, 'green');
      return true;
    } else {
      log('✗ HF Token not configured or invalid', 'red');
      log('  Get token from: https://huggingface.co/settings/tokens', 'yellow');
      return false;
    }
  } catch {
    log('✗ Cannot check HF Token', 'red');
    return false;
  }
}

async function checkFrontend() {
  header('6. FRONTEND FILES (Optional check)');
  
  const frontendFiles = [
    '../frontend/src/components/VirtualTryOn/VirtualTryOn.jsx',
    '../frontend/src/components/VirtualTryOn/VirtualTryOn.css',
  ];
  
  let anyExists = false;
  
  for (const file of frontendFiles) {
    const exists = await checkFileExists(file, path.basename(file)).catch(() => false);
    if (exists) anyExists = true;
  }
  
  if (!anyExists) {
    log('! Frontend files not found (might be in different location)', 'yellow');
  }
  
  return true; // Optional, không fail nếu không tìm thấy
}

async function runAllChecks() {
  console.clear();
  log('╔══════════════════════════════════════════════════════════╗', 'cyan');
  log('║       DEBUG CHECKLIST - VIRTUAL TRY-ON SYSTEM            ║', 'cyan');
  log('╚══════════════════════════════════════════════════════════╝', 'cyan');
  
  const results = [];
  
  results.push(await checkPython());
  results.push(await checkBackendFiles());
  results.push(await checkNodeModules());
  results.push(await checkDirectories());
  results.push(await checkHuggingFaceToken());
  await checkFrontend(); // Optional
  
  // Summary
  header('SUMMARY');
  
  const allPassed = results.every(r => r);
  
  if (allPassed) {
    log('✓ ALL CHECKS PASSED!', 'green');
    log('✓ System is ready for Virtual Try-On', 'green');
    log('\nNext steps:', 'cyan');
    log('1. Start backend: npm start', 'yellow');
    log('2. Test on frontend', 'yellow');
    log('3. Upload test images', 'yellow');
  } else {
    log('✗ SOME CHECKS FAILED', 'red');
    log('\nPlease fix the issues above and run this script again', 'yellow');
    log('\nQuick fixes:', 'cyan');
    log('- Missing Python modules: pip install -r requirements.txt --break-system-packages', 'yellow');
    log('- Missing Node modules: npm install', 'yellow');
    log('- Missing files: Copy from provided package', 'yellow');
  }
  
  console.log('\n' + '='.repeat(60) + '\n');
}

// Run all checks
runAllChecks().catch(console.error);