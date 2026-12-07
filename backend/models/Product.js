const mongoose = require('mongoose');

const productSchema = new mongoose.Schema({
  name: { type: String, required: true },
  category: { type: String, required: true }, // e.g., 'Beers', 'Spirits', 'Cocktails', 'Food'
  price: { type: Number, required: true },
  type: { type: String, enum: ['bar', 'kitchen'], required: true },
  masterInventoryId: { type: mongoose.Schema.Types.ObjectId, ref: 'MasterInventory' },
  deductionVolumeInMl: { type: Number }, // e.g., 30 for 30ml peg, null if not applicable (like food)
}, { timestamps: true });

module.exports = mongoose.model('Product', productSchema);
