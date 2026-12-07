const MasterInventory = require('../models/MasterInventory');
const Product = require('../models/Product');

/**
 * Deducts stock from master inventory based on the items in the order.
 * @param {Array} orderItems - Array of order items containing productId and quantity.
 */
const deductInventoryForOrder = async (orderItems) => {
  const errors = [];
  
  for (const item of orderItems) {
    try {
      const product = await Product.findById(item.productId);
      if (!product) {
        errors.push(`Product not found for ID: ${item.productId}`);
        continue;
      }
      
      // If product has a linked master inventory and deduction volume
      if (product.masterInventoryId && product.deductionVolumeInMl) {
        const totalDeductionMl = product.deductionVolumeInMl * item.quantity;
        
        const masterInv = await MasterInventory.findById(product.masterInventoryId);
        if (!masterInv) {
          errors.push(`Master inventory not found for product: ${product.name}`);
          continue;
        }

        // Check if there is enough stock
        if (masterInv.totalVolumeInMl < totalDeductionMl) {
          // In a strict system, this might throw an error to rollback the transaction.
          // For now, we will flag it.
          errors.push(`Insufficient stock for ${masterInv.name}. Required: ${totalDeductionMl}ml, Available: ${masterInv.totalVolumeInMl}ml`);
        }

        // Deduct the exact fractional volume without rounding errors
        masterInv.totalVolumeInMl -= totalDeductionMl;
        await masterInv.save();
      }
    } catch (err) {
      errors.push(`Error processing inventory for ${item.productId}: ${err.message}`);
    }
  }

  if (errors.length > 0) {
    console.error("Inventory deduction issues:", errors);
    return { success: false, errors };
  }
  
  return { success: true };
};

module.exports = {
  deductInventoryForOrder
};
