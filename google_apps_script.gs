/**
 * ============================================================================
 * GROCERY MART EXPENSE — GOOGLE APPS SCRIPT BACKEND
 * ============================================================================
 * Setup Instructions:
 * 1. Open Google Sheets (https://sheets.new) and create a new spreadsheet.
 * 2. Click Extensions > Apps Script in the Google Sheets menu.
 * 3. Replace the default code in Code.gs with this entire script.
 * 4. Run the function `setupSheets()` once in Apps Script editor to initialize all tabs & headers.
 * 5. Click "Deploy" > "New deployment" (or "Manage deployments" > Edit > "New version" if updating).
 * 6. Select Type: "Web app".
 * 7. Configuration:
 *    - Description: "Grocery Mart Expense API"
 *    - Execute as: "Me"
 *    - Who has access: "Anyone"
 * 8. Click "Deploy", authorize permissions, and copy the Web App URL!
 * 9. Paste the Web App URL into your Flutter app's `GoogleSheetsService`.
 * ============================================================================
 */

function setupSheets() {
  var ss = SpreadsheetApp.getActiveSpreadsheet();

  var sheets = {
    "Categories": ["id", "name"],
    "Suppliers": ["id", "name", "phone", "address", "contactPerson", "note"],
    "Products": ["id", "name", "categoryId", "packing", "size", "supplierId", "buyInPrice", "wholesalePrice", "retailPrice", "lastInvoiceDate", "priceTrend", "photo"],
    "Plannings": ["id", "title", "dateCreated", "status", "totalAmount"],
    "PlanningItems": ["id", "no", "planningId", "productId", "name", "categoryId", "packing", "size", "qtyOrder", "buyInPrice", "wholesalePrice", "retailPrice", "totalPurchasePrice", "status"],
    "Invoices": ["id", "invoiceNo", "invoiceDate", "supplierId", "source", "totalAmount"],
    "InvoiceItems": ["id", "no", "invoiceId", "productId", "planningItemId", "name", "categoryId", "packing", "size", "qty", "buyInPrice", "wholesalePrice", "retailPrice", "subtotal", "priceTrend"]
  };

  for (var name in sheets) {
    var sheet = ss.getSheetByName(name);
    if (!sheet) {
      sheet = ss.insertSheet(name);
    }
    if (sheet.getLastRow() === 0) {
      sheet.appendRow(sheets[name]);
      sheet.getRange(1, 1, 1, sheets[name].length).setFontWeight("bold").setBackground("#e0f2f1");
    }
  }

  // Remove default "Sheet1" if empty
  var defaultSheet = ss.getSheetByName("Sheet1");
  if (defaultSheet && ss.getSheets().length > 1 && defaultSheet.getLastRow() === 0) {
    ss.deleteSheet(defaultSheet);
  }
}

/**
 * Handle GET Requests
 * Supports:
 * - ?action=getAll
 * - ?action=saveCategory&payload={...}
 * - ?action=deleteCategory&id=...
 * - ?action=saveSupplier&payload={...}
 * - ?action=deleteSupplier&id=...
 * - ?action=saveProduct&payload={...}
 * - ?action=deleteProduct&id=...
 * - ?action=savePlanning&payload={...}
 * - ?action=deletePlanning&id=...
 * - ?action=saveInvoice&payload={...}
 */
function doGet(e) {
  try {
    var action = (e && e.parameter && e.parameter.action) ? e.parameter.action : "getAll";
    var payload = null;
    if (e && e.parameter && e.parameter.payload) {
      payload = JSON.parse(e.parameter.payload);
    }

    if (action === "getAll") {
      return jsonResponse({ status: "success", data: getAllData() });
    }

    // CATEGORIES
    if (action === "saveCategory" && payload) {
      saveRecord("Categories", payload, ["id", "name"]);
      return jsonResponse({ status: "success", message: "Category saved" });
    }
    if (action === "deleteCategory") {
      deleteRecord("Categories", e.parameter.id);
      return jsonResponse({ status: "success", message: "Category deleted" });
    }

    // SUPPLIERS
    if (action === "saveSupplier" && payload) {
      saveRecord("Suppliers", payload, ["id", "name", "phone", "address", "contactPerson", "note"]);
      return jsonResponse({ status: "success", message: "Supplier saved" });
    }
    if (action === "deleteSupplier") {
      deleteRecord("Suppliers", e.parameter.id);
      return jsonResponse({ status: "success", message: "Supplier deleted" });
    }

    // PRODUCTS
    if (action === "saveProduct" && payload) {
      saveRecord("Products", payload, ["id", "name", "categoryId", "packing", "size", "supplierId", "buyInPrice", "wholesalePrice", "retailPrice", "lastInvoiceDate", "priceTrend", "photo"]);
      return jsonResponse({ status: "success", message: "Product saved" });
    }
    if (action === "deleteProduct") {
      deleteRecord("Products", e.parameter.id);
      return jsonResponse({ status: "success", message: "Product deleted" });
    }

    // PLANNING
    if (action === "savePlanning" && payload) {
      savePlanningWithItems(payload);
      return jsonResponse({ status: "success", message: "Planning saved" });
    }
    if (action === "deletePlanning") {
      deletePlanningWithItems(e.parameter.id);
      return jsonResponse({ status: "success", message: "Planning deleted" });
    }

    // INVOICE
    if (action === "saveInvoice" && payload) {
      saveInvoiceWithItemsAndUpdates(payload);
      return jsonResponse({ status: "success", message: "Invoice saved" });
    }

    return jsonResponse({ status: "error", message: "Invalid action: " + action });
  } catch (err) {
    return jsonResponse({ status: "error", message: err.toString() });
  }
}

/**
 * Handle POST Requests
 */
function doPost(e) {
  try {
    var body = {};
    if (e && e.postData && e.postData.contents) {
      body = JSON.parse(e.postData.contents);
    } else if (e && e.parameter && e.parameter.payload) {
      body = JSON.parse(e.parameter.payload);
    }

    var action = body.action || (e && e.parameter ? e.parameter.action : null);

    if (action === "getAll") {
      return jsonResponse({ status: "success", data: getAllData() });
    }

    // CATEGORIES
    if (action === "saveCategory") {
      var cat = body.category || body;
      saveRecord("Categories", cat, ["id", "name"]);
      return jsonResponse({ status: "success", message: "Category saved" });
    }
    if (action === "deleteCategory") {
      deleteRecord("Categories", body.id || (e && e.parameter ? e.parameter.id : null));
      return jsonResponse({ status: "success", message: "Category deleted" });
    }

    // SUPPLIERS
    if (action === "saveSupplier") {
      var sup = body.supplier || body;
      saveRecord("Suppliers", sup, ["id", "name", "phone", "address", "contactPerson", "note"]);
      return jsonResponse({ status: "success", message: "Supplier saved" });
    }
    if (action === "deleteSupplier") {
      deleteRecord("Suppliers", body.id || (e && e.parameter ? e.parameter.id : null));
      return jsonResponse({ status: "success", message: "Supplier deleted" });
    }

    // PRODUCTS
    if (action === "saveProduct") {
      var prod = body.product || body;
      saveRecord("Products", prod, ["id", "name", "categoryId", "packing", "size", "supplierId", "buyInPrice", "wholesalePrice", "retailPrice", "lastInvoiceDate", "priceTrend", "photo"]);
      return jsonResponse({ status: "success", message: "Product saved" });
    }
    if (action === "deleteProduct") {
      deleteRecord("Products", body.id || (e && e.parameter ? e.parameter.id : null));
      return jsonResponse({ status: "success", message: "Product deleted" });
    }

    // PLANNING
    if (action === "savePlanning") {
      var plan = body.planning || body;
      savePlanningWithItems(plan);
      return jsonResponse({ status: "success", message: "Planning saved" });
    }
    if (action === "deletePlanning") {
      deletePlanningWithItems(body.id || (e && e.parameter ? e.parameter.id : null));
      return jsonResponse({ status: "success", message: "Planning deleted" });
    }

    // INVOICE
    if (action === "saveInvoice") {
      var inv = body.invoice || body;
      saveInvoiceWithItemsAndUpdates(inv);
      return jsonResponse({ status: "success", message: "Invoice saved and products/planning updated" });
    }

    return jsonResponse({ status: "error", message: "Unknown action: " + action });
  } catch (err) {
    return jsonResponse({ status: "error", message: err.toString() });
  }
}

// Helper: Fetch all data from all sheets
function getAllData() {
  return {
    categories: getSheetObjects("Categories"),
    suppliers: getSheetObjects("Suppliers"),
    products: getSheetObjects("Products"),
    plannings: getPlanningsWithItems(),
    invoices: getInvoicesWithItems()
  };
}

// Helper: Read a sheet as list of objects
function getSheetObjects(sheetName) {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var sheet = ss.getSheetByName(sheetName);
  if (!sheet) return [];

  var data = sheet.getDataRange().getValues();
  if (data.length <= 1) return [];

  var headers = data[0];
  var result = [];

  for (var i = 1; i < data.length; i++) {
    var row = data[i];
    var obj = {};
    for (var j = 0; j < headers.length; j++) {
      obj[headers[j]] = row[j];
    }
    result.push(obj);
  }
  return result;
}

// Helper: Save/Update record by id
function saveRecord(sheetName, record, headers) {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var sheet = ss.getSheetByName(sheetName);
  if (!sheet) return;

  var data = sheet.getDataRange().getValues();
  var rowIndex = -1;

  for (var i = 1; i < data.length; i++) {
    if (String(data[i][0]) === String(record.id)) {
      rowIndex = i + 1; // 1-based index
      break;
    }
  }

  var rowValues = headers.map(function(h) {
    return record[h] !== undefined && record[h] !== null ? record[h] : "";
  });

  if (rowIndex > 0) {
    sheet.getRange(rowIndex, 1, 1, headers.length).setValues([rowValues]);
  } else {
    sheet.appendRow(rowValues);
  }
}

// Helper: Delete record by id
function deleteRecord(sheetName, id) {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var sheet = ss.getSheetByName(sheetName);
  if (!sheet) return;

  var data = sheet.getDataRange().getValues();
  for (var i = 1; i < data.length; i++) {
    if (String(data[i][0]) === String(id)) {
      sheet.deleteRow(i + 1);
      break;
    }
  }
}

// Get Plannings with child items
function getPlanningsWithItems() {
  var headers = getSheetObjects("Plannings");
  var allItems = getSheetObjects("PlanningItems");

  return headers.map(function(h) {
    h.items = allItems.filter(function(it) {
      return String(it.planningId) === String(h.id);
    });
    return h;
  });
}

// Save Planning Header + Items
function savePlanningWithItems(planning) {
  saveRecord("Plannings", {
    id: planning.id,
    title: planning.title,
    dateCreated: planning.dateCreated,
    status: planning.status,
    totalAmount: planning.totalAmount
  }, ["id", "title", "dateCreated", "status", "totalAmount"]);

  // Delete existing items for this planning and re-insert
  deleteItemsByParentId("PlanningItems", "planningId", planning.id);

  if (planning.items && planning.items.length > 0) {
    var pHeaders = ["id", "no", "planningId", "productId", "name", "categoryId", "packing", "size", "qtyOrder", "buyInPrice", "wholesalePrice", "retailPrice", "totalPurchasePrice", "status"];
    planning.items.forEach(function(item) {
      item.planningId = planning.id;
      saveRecord("PlanningItems", item, pHeaders);
    });
  }
}

function deletePlanningWithItems(id) {
  deleteRecord("Plannings", id);
  deleteItemsByParentId("PlanningItems", "planningId", id);
}

// Get Invoices with child items
function getInvoicesWithItems() {
  var headers = getSheetObjects("Invoices");
  var allItems = getSheetObjects("InvoiceItems");

  return headers.map(function(h) {
    h.items = allItems.filter(function(it) {
      return String(it.invoiceId) === String(h.id);
    });
    return h;
  });
}

// Save Invoice, compute price trends, update product master prices and mark planning items
function saveInvoiceWithItemsAndUpdates(invoice) {
  saveRecord("Invoices", {
    id: invoice.id,
    invoiceNo: invoice.invoiceNo,
    invoiceDate: invoice.invoiceDate,
    supplierId: invoice.supplierId,
    source: invoice.source,
    totalAmount: invoice.totalAmount
  }, ["id", "invoiceNo", "invoiceDate", "supplierId", "source", "totalAmount"]);

  deleteItemsByParentId("InvoiceItems", "invoiceId", invoice.id);

  var products = getSheetObjects("Products");
  var invHeaders = ["id", "no", "invoiceId", "productId", "planningItemId", "name", "categoryId", "packing", "size", "qty", "buyInPrice", "wholesalePrice", "retailPrice", "subtotal", "priceTrend"];

  if (invoice.items && invoice.items.length > 0) {
    invoice.items.forEach(function(item) {
      item.invoiceId = invoice.id;

      // Find matching product
      if (item.productId) {
        var prod = products.find(function(p) { return String(p.id) === String(item.productId); });
        if (prod) {
          var prevBuyIn = Number(prod.buyInPrice || 0);
          var newBuyIn = Number(item.buyInPrice || 0);
          var trend = "same";
          if (newBuyIn > prevBuyIn) trend = "up";
          else if (newBuyIn < prevBuyIn) trend = "down";

          item.priceTrend = trend;

          // Update product master
          prod.buyInPrice = item.buyInPrice;
          prod.wholesalePrice = item.wholesalePrice;
          prod.retailPrice = item.retailPrice;
          prod.lastInvoiceDate = invoice.invoiceDate;
          prod.priceTrend = trend;

          saveRecord("Products", prod, ["id", "name", "categoryId", "packing", "size", "supplierId", "buyInPrice", "wholesalePrice", "retailPrice", "lastInvoiceDate", "priceTrend", "photo"]);
        }
      }

      saveRecord("InvoiceItems", item, invHeaders);

      // If planning item linked, update planning item status
      if (item.planningItemId) {
        updatePlanningItemStatus(item.planningItemId, "invoiced");
      }
    });
  }
}

// Update Planning Item Status
function updatePlanningItemStatus(planningItemId, status) {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var sheet = ss.getSheetByName("PlanningItems");
  if (!sheet) return;

  var data = sheet.getDataRange().getValues();
  if (data.length <= 1) return;

  var headers = data[0];
  var statusColIndex = headers.indexOf("status");
  if (statusColIndex === -1) return;

  for (var i = 1; i < data.length; i++) {
    if (String(data[i][0]) === String(planningItemId)) {
      sheet.getRange(i + 1, statusColIndex + 1).setValue(status);
      break;
    }
  }
}

// Delete child items matching parent id
function deleteItemsByParentId(sheetName, fkColumnName, parentId) {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var sheet = ss.getSheetByName(sheetName);
  if (!sheet) return;

  var data = sheet.getDataRange().getValues();
  if (data.length <= 1) return;

  var headers = data[0];
  var fkIndex = headers.indexOf(fkColumnName);
  if (fkIndex === -1) return;

  for (var i = data.length - 1; i >= 1; i--) {
    if (String(data[i][fkIndex]) === String(parentId)) {
      sheet.deleteRow(i + 1);
    }
  }
}

// Output JSON response with CORS headers
function jsonResponse(data) {
  return ContentService
    .createTextOutput(JSON.stringify(data))
    .setMimeType(ContentService.MimeType.JSON);
}
