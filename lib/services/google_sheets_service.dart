import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

import '../models/category.dart';
import '../models/invoice.dart';
import '../models/planning.dart';
import '../models/product.dart';
import '../models/supplier.dart';

/// Service to synchronize data with Google Sheets via Google Apps Script Web App
class GoogleSheetsService {
  /// Default deployed Google Apps Script Web App URL
  static const String defaultUrl =
      'https://script.google.com/macros/s/AKfycbzeyL4ZmHPEp-90rmArGMd_09Hz56QID-F7ZiOVlDiDAMun2ajPvICTlLdafD8ZtoGq/exec';

  String webAppUrl;

  GoogleSheetsService({
    this.webAppUrl = defaultUrl,
  });

  bool get isConfigured => webAppUrl.trim().isNotEmpty;

  /// Helper to send HTTP POST request and follow Google Apps Script 302/307 redirects
  Future<Map<String, dynamic>?> _sendPost(Map<String, dynamic> body) async {
    if (!isConfigured) return null;

    // Step 1: Try HTTP POST
    try {
      final client = HttpClient();
      final uri = Uri.parse(webAppUrl);

      var request = await client.postUrl(uri);
      request.followRedirects = false;
      request.headers.set('Content-Type', 'application/json');
      request.write(jsonEncode(body));

      var response = await request.close();

      if (response.statusCode >= 300 && response.statusCode < 400) {
        final redirectUrl = response.headers.value(HttpHeaders.locationHeader) ??
            response.headers.value('location');
        if (redirectUrl != null && redirectUrl.isNotEmpty) {
          final redirectUri = Uri.parse(redirectUrl);
          final getRequest = await client.getUrl(redirectUri);
          getRequest.followRedirects = true;
          response = await getRequest.close();
        }
      }

      final responseBody = await response.transform(utf8.decoder).join();
      client.close();

      if (responseBody.trim().isNotEmpty) {
        try {
          final resMap = jsonDecode(responseBody) as Map<String, dynamic>;
          if (resMap['status'] == 'success') return resMap;
        } catch (_) {}
      }
    } catch (e) {
      if (kDebugMode) {
        print('GoogleSheetsService POST Error: $e');
      }
    }

    // Step 2: Reliable fallback via GET query parameters for Apps Script
    try {
      final action = body['action']?.toString() ?? '';
      final payloadData = body['product'] ??
          body['category'] ??
          body['supplier'] ??
          body['planning'] ??
          body['invoice'] ??
          body;
      final payloadStr = Uri.encodeComponent(jsonEncode(payloadData));

      final fallbackUrl = '$webAppUrl?action=$action&payload=$payloadStr';
      return await _sendGetByUrl(fallbackUrl);
    } catch (e) {
      if (kDebugMode) {
        print('GoogleSheetsService Fallback GET Error: $e');
      }
      return null;
    }
  }

  /// Helper to send HTTP GET request by URL
  Future<Map<String, dynamic>?> _sendGetByUrl(String url) async {
    if (!isConfigured) return null;

    try {
      final client = HttpClient();
      final uri = Uri.parse(url);
      var request = await client.getUrl(uri);
      request.followRedirects = false;

      var response = await request.close();

      if (response.statusCode >= 300 && response.statusCode < 400) {
        final redirectUrl = response.headers.value(HttpHeaders.locationHeader) ??
            response.headers.value('location');
        if (redirectUrl != null && redirectUrl.isNotEmpty) {
          final redirectUri = Uri.parse(redirectUrl);
          final getRequest = await client.getUrl(redirectUri);
          getRequest.followRedirects = true;
          response = await getRequest.close();
        }
      }

      final responseBody = await response.transform(utf8.decoder).join();
      client.close();

      if (responseBody.trim().isEmpty) return null;

      return jsonDecode(responseBody) as Map<String, dynamic>;
    } catch (e) {
      if (kDebugMode) {
        print('GoogleSheetsService GET Error: $e');
      }
      return null;
    }
  }

  /// Fetch all data from Google Sheets
  Future<Map<String, dynamic>?> fetchAllData() async {
    return await _sendGetByUrl('$webAppUrl?action=getAll');
  }

  /// Save / Update Product
  Future<bool> saveProduct(Product product) async {
    final res = await _sendPost({
      'action': 'saveProduct',
      'product': {
        'id': product.id,
        'name': product.name,
        'categoryId': product.categoryId,
        'packing': product.packing,
        'size': product.size,
        'supplierId': product.supplierId,
        'buyInPrice': product.buyInPrice,
        'wholesalePrice': product.wholesalePrice,
        'retailPrice': product.retailPrice,
        'lastInvoiceDate': product.lastInvoiceDate?.toIso8601String(),
        'priceTrend': product.priceTrend.name,
        'photo': product.photo,
      },
    });
    return res != null && res['status'] == 'success';
  }

  /// Delete Product
  Future<bool> deleteProduct(String id) async {
    final res = await _sendPost({
      'action': 'deleteProduct',
      'id': id,
    });
    return res != null && res['status'] == 'success';
  }

  /// Save / Update Category
  Future<bool> saveCategory(ProductCategory category) async {
    final res = await _sendPost({
      'action': 'saveCategory',
      'category': category.toJson(),
    });
    return res != null && res['status'] == 'success';
  }

  /// Delete Category
  Future<bool> deleteCategory(String id) async {
    final res = await _sendPost({
      'action': 'deleteCategory',
      'id': id,
    });
    return res != null && res['status'] == 'success';
  }

  /// Save / Update Supplier
  Future<bool> saveSupplier(Supplier supplier) async {
    final res = await _sendPost({
      'action': 'saveSupplier',
      'supplier': supplier.toJson(),
    });
    return res != null && res['status'] == 'success';
  }

  /// Delete Supplier
  Future<bool> deleteSupplier(String id) async {
    final res = await _sendPost({
      'action': 'deleteSupplier',
      'id': id,
    });
    return res != null && res['status'] == 'success';
  }

  /// Save / Update Planning Header + Items
  Future<bool> savePlanning(PlanningHeader planning) async {
    final res = await _sendPost({
      'action': 'savePlanning',
      'planning': {
        'id': planning.id,
        'title': planning.title,
        'dateCreated': planning.dateCreated.toIso8601String(),
        'status': planning.status.name,
        'totalAmount': planning.totalAmount,
        'items': planning.items.map((item) => {
          'id': item.id,
          'no': item.no,
          'productId': item.productId,
          'name': item.name,
          'categoryId': item.categoryId,
          'packing': item.packing,
          'size': item.size,
          'qtyOrder': item.qtyOrder,
          'buyInPrice': item.buyInPrice,
          'wholesalePrice': item.wholesalePrice,
          'retailPrice': item.retailPrice,
          'totalPurchasePrice': item.totalPurchasePrice,
          'status': item.status.name,
        }).toList(),
      },
    });
    return res != null && res['status'] == 'success';
  }

  /// Delete Planning
  Future<bool> deletePlanning(String id) async {
    final res = await _sendPost({
      'action': 'deletePlanning',
      'id': id,
    });
    return res != null && res['status'] == 'success';
  }

  /// Save Invoice, compute price trends, and update products
  Future<bool> saveInvoice(InvoiceHeader invoice) async {
    final res = await _sendPost({
      'action': 'saveInvoice',
      'invoice': {
        'id': invoice.id,
        'invoiceNo': invoice.invoiceNo,
        'invoiceDate': invoice.invoiceDate.toIso8601String(),
        'supplierId': invoice.supplierId,
        'source': invoice.source.name,
        'totalAmount': invoice.totalAmount,
        'items': invoice.items.map((item) => {
          'id': item.id,
          'no': item.no,
          'productId': item.productId,
          'planningItemId': item.planningItemId,
          'name': item.name,
          'categoryId': item.categoryId,
          'packing': item.packing,
          'size': item.size,
          'qty': item.qty,
          'buyInPrice': item.buyInPrice,
          'wholesalePrice': item.wholesalePrice,
          'retailPrice': item.retailPrice,
          'subtotal': item.subtotal,
          'priceTrend': item.priceTrend.name,
        }).toList(),
      },
    });
    return res != null && res['status'] == 'success';
  }
}
