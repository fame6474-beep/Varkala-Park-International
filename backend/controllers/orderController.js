const Order = require('../models/Order');
const KOT = require('../models/KOT');
const { deductInventoryForOrder } = require('../services/inventoryService');

const createOrder = async (req, res) => {
  try {
    const { tableId, items, subtotal, taxes, total, paymentMethod } = req.body;

    if (!items || items.length === 0) {
      return res.status(400).json({ success: false, message: 'No items provided' });
    }

    // 1. Create the order
    const order = new Order({
      tableId,
      items,
      subtotal,
      taxes,
      total,
      paymentMethod
    });

    await order.save();

    // 2. Deduct inventory via the peg-conversion engine
    const inventoryResult = await deductInventoryForOrder(items);

    // 3. Route KOTs (Kitchen vs Bar)
    const barItems = items.filter(item => item.type === 'bar');
    const kitchenItems = items.filter(item => item.type === 'kitchen');

    if (barItems.length > 0) {
      const barKOT = new KOT({
        orderId: order._id,
        tableId: tableId,
        destination: 'BAR',
        items: barItems.map(i => ({ productId: i.productId, name: i.name, quantity: i.quantity }))
      });
      await barKOT.save();
    }

    if (kitchenItems.length > 0) {
      const kitchenKOT = new KOT({
        orderId: order._id,
        tableId: tableId,
        destination: 'KITCHEN',
        items: kitchenItems.map(i => ({ productId: i.productId, name: i.name, quantity: i.quantity }))
      });
      await kitchenKOT.save();
    }

    res.status(201).json({ 
      success: true, 
      order, 
      inventoryDeducted: inventoryResult.success,
      inventoryErrors: inventoryResult.errors || []
    });

  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

module.exports = {
  createOrder
};
