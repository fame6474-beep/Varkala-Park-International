const mongoose = require('mongoose');

const masterInventorySchema = new mongoose.Schema({
  name: { type: String, required: true },
  totalVolumeInMl: { type: Number, required: true },
  unitType: { type: String, enum: ['bottle', 'keg', 'other'], required: true },
  totalBottles: { type: Number, default: 0 },
  reorderThreshold: { type: Number, required: true }, // Threshold in ml
}, { timestamps: true });

module.exports = mongoose.model('MasterInventory', masterInventorySchema);
