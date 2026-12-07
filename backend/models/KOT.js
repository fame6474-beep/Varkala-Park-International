const mongoose = require('mongoose');

const kotItemSchema = new mongoose.Schema({
  productId: { type: mongoose.Schema.Types.ObjectId, ref: 'Product', required: true },
  name: { type: String, required: true },
  quantity: { type: Number, required: true },
  status: { type: String, enum: ['pending', 'preparing', 'completed'], default: 'pending' }
});

const kotSchema = new mongoose.Schema({
  orderId: { type: mongoose.Schema.Types.ObjectId, ref: 'Order', required: true },
  tableId: { type: String, required: true },
  destination: { type: String, enum: ['BAR', 'KITCHEN'], required: true },
  items: [kotItemSchema],
  status: { type: String, enum: ['pending', 'completed'], default: 'pending' },
}, { timestamps: true });

module.exports = mongoose.model('KOT', kotSchema);
