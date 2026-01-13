const express = require('express');
const router = express.Router();
const { pool } = require('../../config/db');
const { authenticate } = require('../middleware/auth');

pool.getConnection()
  .then(connection => {
    console.log('[Cart] Successfully connected to MySQL database');
    connection.release();
  })
  .catch(err => {
    console.error('[Cart] Error connecting to MySQL database:', err.message);
  });

router.get('/', authenticate, async (req, res) => {
  console.log(`[GET /api/cart] Request: userId=${req.user?.id}`);
  try {
    const [cartItems] = await pool.query(
      `SELECT ci.*, p.name, p.price, p.image, p.sizes, p.colors, p.variants 
       FROM cart_items ci 
       JOIN products p ON ci.productId = p.id 
       WHERE ci.userId = ?`,
      [req.user.id]
    );
    const formattedItems = cartItems.map(item => {
      let parsedSize = [];
      let parsedColor = [];
      let parsedSizes = [];
      let parsedColors = [];
      let parsedVariants = [];
      let parsedDesignData = null; // THÊM MỚI

      // Parse size from cart_items
      try {
        if (item.size && typeof item.size === 'string') {
          parsedSize = JSON.parse(item.size);
        }
      } catch (err) {
        // Nếu parse lỗi, giả định là string đơn lẻ
        parsedSize = item.size && typeof item.size === 'string' ? [item.size] : [];
      }

      // Parse color from cart_items
      try {
        if (item.color && typeof item.color === 'string') {
          parsedColor = JSON.parse(item.color);
        }
      } catch (err) {
        parsedColor = item.color && typeof item.color === 'string' ? [item.color] : [];
      }
      
      // Parse design_data from cart_items
      try {
        if (item.design_data && typeof item.design_data === 'string') {
          parsedDesignData = JSON.parse(item.design_data);
        }
      } catch (err) {
        console.error(`[GET /api/cart] JSON parse error for design_data: userId=${req.user.id}, productId=${item.productId}, message=`, err.message);
        parsedDesignData = null;
      }


      // Parse sizes from products
      try {
        if (item.sizes && typeof item.sizes === 'string') {
          parsedSizes = item.sizes.split(',').filter(Boolean); // Lấy từ DB, có thể là string
        }
      } catch (err) {
        parsedSizes = item.sizes && typeof item.sizes === 'string' ? [item.sizes] : [];
      }

      // Parse colors from products
      try {
        if (item.colors && typeof item.colors === 'string') {
          parsedColors = item.colors.split(',').filter(Boolean); // Lấy từ DB, có thể là string
        }
      } catch (err) {
        parsedColors = item.colors && typeof item.colors === 'string' ? [item.colors] : [];
      }

      // Parse variants from products
      try {
        if (item.variants && typeof item.variants === 'string') {
          parsedVariants = JSON.parse(item.variants);
        }
      } catch (err) {
        parsedVariants = item.variants && typeof item.variants === 'string' ? [item.variants] : [];
      }

      return {
        productId: item.productId,
        quantity: item.quantity,
        name: item.name,
        price: item.price,
        image: item.image,
        sizes: parsedSizes,
        colors: parsedColors,
        variants: parsedVariants,
        size: parsedSize[0] || item.size, // Lấy phần tử đầu tiên hoặc giữ nguyên string
        color: parsedColor[0] || item.color, // Lấy phần tử đầu tiên hoặc giữ nguyên string
        design_data: parsedDesignData // THÊM MỚI
      };
    });
    console.log(`[GET /api/cart] Success: userId=${req.user.id}, items=`, formattedItems);
    res.json({ cart: formattedItems });
  } catch (err) {
    console.error(`[GET /api/cart] Error: userId=${req.user.id}, message=`, err.message);
    res.status(500).json({ message: `Lỗi lấy giỏ hàng: ${err.message}` });
  }
});

router.post('/', authenticate, async (req, res) => {
  const { productId, quantity, size, color, design_data } = req.body; // THÊM design_data
  console.log(`[POST /api/cart] Request: userId=${req.user?.id}, productId=${productId}, quantity=${quantity}, size=${JSON.stringify(size)}, color=${JSON.stringify(color)}, hasDesign=${!!design_data}`);
  
  const numProductId = Number(productId);
  const numQuantity = Number(quantity);
  
  if (!numProductId || !Number.isInteger(numProductId) || !numQuantity || !Number.isInteger(numQuantity) || numQuantity <= 0) {
    console.log(`[POST /api/cart] Invalid input: productId=${productId}, quantity=${quantity}`);
    return res.status(400).json({ message: 'Product ID hoặc số lượng không hợp lệ' });
  }
  // size/color được gửi từ FE dưới dạng mảng (đã fix trong api.js)
  if (!size || !color || (Array.isArray(size) && size.length === 0) || (Array.isArray(color) && color.length === 0)) {
    console.log(`[POST /api/cart] Missing size or color: size=${size}, color=${color}`);
    return res.status(400).json({ message: 'Vui lòng chọn kích thước và màu sắc' });
  }

  try {
    const sizeArray = Array.isArray(size) ? size : [size];
    const colorArray = Array.isArray(color) ? color : [color];
    const designDataStr = design_data ? JSON.stringify(design_data) : null; // CHUYỂN design_data THÀNH STRING

    const [product] = await pool.query('SELECT id FROM products WHERE id = ?', [numProductId]);
    if (!product[0]) {
      console.log(`[POST /api/cart] Product not found: productId=${numProductId}`);
      return res.status(404).json({ message: 'Sản phẩm không tồn tại' });
    }
    
    // ĐIỀU KIỆN TÌM KIẾM ĐỘC NHẤT: Bổ sung design_data vào WHERE
    const [existingItem] = await pool.query(
      `SELECT id, quantity FROM cart_items 
       WHERE userId = ? AND productId = ? AND size = ? AND color = ?
       AND (design_data = ? OR (design_data IS NULL AND ? IS NULL))`, // THÊM design_data
      [req.user.id, numProductId, JSON.stringify(sizeArray), JSON.stringify(colorArray), designDataStr, designDataStr]
    );

    if (existingItem.length > 0) {
      const newQuantity = existingItem[0].quantity + numQuantity;
      await pool.query(
        'UPDATE cart_items SET quantity = ? WHERE id = ?',
        [newQuantity, existingItem[0].id]
      );
      console.log(`[POST /api/cart] Updated: userId=${req.user.id}, productId=${numProductId}, size=${sizeArray}, color=${colorArray}, newQuantity=${newQuantity}`);
    } else {
      await pool.query(
        'INSERT INTO cart_items (userId, productId, quantity, size, color, design_data) VALUES (?, ?, ?, ?, ?, ?)', // THÊM design_data
        [req.user.id, numProductId, numQuantity, JSON.stringify(sizeArray), JSON.stringify(colorArray), designDataStr]
      );
      console.log(`[POST /api/cart] Added: userId=${req.user.id}, productId=${numProductId}, size=${sizeArray}, color=${colorArray}, quantity=${numQuantity}, hasDesign=${!!design_data}`);
    }
    res.status(201).json({ message: 'Thêm vào giỏ hàng thành công' });
  } catch (err) {
    console.error(`[POST /api/cart] Error: userId=${req.user.id}, productId=${numProductId}, message=`, err.message);
    res.status(500).json({ message: `Lỗi thêm vào giỏ hàng: ${err.message}` });
  }
});

router.put('/:productId', authenticate, async (req, res) => {
  const { quantity, size, color, design_data } = req.body; // THÊM design_data
  const productId = parseInt(req.params.productId);
  console.log(`[PUT /api/cart] Request: userId=${req.user?.id}, productId=${productId}, quantity=${quantity}, size=${JSON.stringify(size)}, color=${JSON.stringify(color)}, hasDesign=${!!design_data}`);
  
  if (!Number.isInteger(quantity) || quantity <= 0) {
    console.log(`[PUT /api/cart] Invalid quantity: productId=${productId}, quantity=${quantity}`);
    return res.status(400).json({ message: 'Số lượng không hợp lệ' });
  }
  if (!size || !color) {
    console.log(`[PUT /api/cart] Missing size or color: size=${size}, color=${color}`);
    return res.status(400).json({ message: 'Vui lòng chọn kích thước và màu sắc' });
  }

  try {
    const sizeArray = Array.isArray(size) ? size : [size];
    const colorArray = Array.isArray(color) ? color : [color];
    const designDataStr = design_data ? JSON.stringify(design_data) : null; // CHUYỂN design_data THÀNH STRING

    const [product] = await pool.query('SELECT id FROM products WHERE id = ?', [productId]);
    if (!product[0]) {
      console.log(`[PUT /api/cart] Product not found: productId=${productId}`);
      return res.status(404).json({ message: 'Sản phẩm không tồn tại' });
    }

    // ĐIỀU KIỆN TÌM KIẾM ĐỘC NHẤT: Bổ sung design_data vào WHERE (và UPDATE design_data)
    const [result] = await pool.query(
      `UPDATE cart_items SET quantity = ?, design_data = ?
       WHERE userId = ? AND productId = ? AND size = ? AND color = ? 
       AND (design_data = ? OR (design_data IS NULL AND ? IS NULL))`, // design_data là điều kiện WHERE
      [
        quantity, 
        designDataStr, // design_data được UPDATE nếu có (dù nó không thay đổi)
        req.user.id, 
        productId, 
        JSON.stringify(sizeArray), 
        JSON.stringify(colorArray), 
        designDataStr, designDataStr // Cần thiết để tìm đúng item
      ]
    );
    if (result.affectedRows === 0) {
      console.log(`[PUT /api/cart] Cart item not found: userId=${req.user.id}, productId=${productId}, size=${sizeArray}, color=${colorArray}`);
      return res.status(404).json({ message: 'Sản phẩm không có trong giỏ hàng với thông tin này' });
    }
    console.log(`[PUT /api/cart] Updated: userId=${req.user.id}, productId=${productId}, size=${sizeArray}, color=${colorArray}, quantity=${quantity}, hasDesign=${!!design_data}`);
    res.json({ message: 'Cập nhật giỏ hàng thành công' });
  } catch (err) {
    console.error(`[PUT /api/cart] Error: userId=${req.user.id}, productId=${productId}, message=`, err.message);
    res.status(500).json({ message: `Lỗi cập nhật giỏ hàng: ${err.message}` });
  }
});

router.delete('/:productId', authenticate, async (req, res) => {
  const productId = parseInt(req.params.productId);
  const { size, color, design_data } = req.query; // THÊM design_data từ query
  console.log(`[DELETE /api/cart] Request: userId=${req.user?.id}, productId=${productId}, size=${size}, color=${color}, hasDesign=${!!design_data}`);
  
  if (!size || !color) {
    console.log(`[DELETE /api/cart] Missing size or color: size=${size}, color=${color}`);
    return res.status(400).json({ message: 'Vui lòng cung cấp kích thước và màu sắc' });
  }

  try {
    // size/color từ query đã được stringify từ FE
    const sizeJson = size;
    const colorJson = color;
    const designDataStr = design_data || null; // design_data từ query đã được stringify

    // ĐIỀU KIỆN TÌM KIẾM ĐỘC NHẤT: Bổ sung design_data vào WHERE
    const [result] = await pool.query(
      `DELETE FROM cart_items 
       WHERE userId = ? AND productId = ? AND size = ? AND color = ?
       AND (design_data = ? OR (design_data IS NULL AND ? IS NULL))`, // THÊM design_data
      [req.user.id, productId, sizeJson, colorJson, designDataStr, designDataStr]
    );
    if (result.affectedRows === 0) {
      console.log(`[DELETE /api/cart] Cart item not found: userId=${req.user.id}, productId=${productId}, size=${sizeJson}, color=${colorJson}, hasDesign=${!!design_data}`);
      return res.status(404).json({ message: 'Sản phẩm không có trong giỏ hàng với thông tin này' });
    }
    console.log(`[DELETE /api/cart] Removed: userId=${req.user.id}, productId=${productId}, size=${sizeJson}, color=${colorJson}`);
    res.json({ message: 'Xóa sản phẩm khỏi giỏ hàng thành công' });
  } catch (err) {
    console.error(`[DELETE /api/cart] Error: userId=${req.user.id}, productId=${productId}, message=`, err.message);
    res.status(500).json({ message: `Lỗi xóa sản phẩm: ${err.message}` });
  }
});

router.delete('/', authenticate, async (req, res) => {
  console.log(`[DELETE /api/cart (all)] Request: userId=${req.user?.id}`);
  
  try {
    const [result] = await pool.query(
      'DELETE FROM cart_items WHERE userId = ?',
      [req.user.id]
    );
    console.log(`[DELETE /api/cart (all)] Cleared: userId=${req.user.id}, items removed=${result.affectedRows}`);
    res.json({ message: 'Đã xóa toàn bộ giỏ hàng thành công' });
  } catch (err) {
    console.error(`[DELETE /api/cart (all)] Error: userId=${req.user.id}, message=`, err.message);
    res.status(500).json({ message: `Lỗi xóa giỏ hàng: ${err.message}` });
  }
});

module.exports = router;