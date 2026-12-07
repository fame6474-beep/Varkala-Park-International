const mongoose = require('mongoose');

const orderItemSchema = new mongoose.Schema({
  productId: { type: mongoose.Schema.Types.ObjectId, ref: 'Product', required: true },
  name: { type: String, required: true },
  price: { type: Number, required: true },
  quantity: { type: Number, required: true, default: 1 },
  type: { type: String, enum: ['bar', 'kitchen'], required: true },
});

const orderSchema = new mongoose.Schema({
  tableId: { type: String, required: true }, // or tab name
  items: [orderItemSchema],
  status: { type: String, enum: ['open', 'closed', 'cancelled'], default: 'open' },
  subtotal: { type: Number, required: true, default: 0 },
  taxes: { type: Number, required: true, default: 0 },
  total: { type: Number, required: true, default: 0 },
  paymentMethod: { type: String, enum: ['cash', 'card', 'upi', null], default: null },
}, { timestamps: true });

module.exports = mongoose.model('Order', orderSchema);
