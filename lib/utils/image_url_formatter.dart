import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

/// Helper to sanitize, format and resolve product photo URLs
/// Handles direct image URLs, Google Drive, Dropbox, Unsplash, and e-commerce product webpage links
class ImageUrlFormatter {
  /// Converts sharing URLs into direct image source URLs
  static String? format(String? url) {
    if (url == null) return null;
    var trimmed = url.trim();
    if (trimmed.isEmpty) return null;

    // Remove surrounding quotes if present
    if ((trimmed.startsWith('"') && trimmed.endsWith('"')) ||
        (trimmed.startsWith("'") && trimmed.endsWith("'"))) {
      trimmed = trimmed.substring(1, trimmed.length - 1).trim();
    }

    if (trimmed.isEmpty) return null;

    // Convert Google Drive view/file sharing link to direct image link
    // e.g. https://drive.google.com/file/d/FILE_ID/view?usp=sharing
    // -> https://lh3.googleusercontent.com/d/FILE_ID
    if (trimmed.contains('drive.google.com/file/d/')) {
      final regExp = RegExp(r'drive\.google\.com/file/d/([a-zA-Z0-9_-]+)');
      final match = regExp.firstMatch(trimmed);
      if (match != null && match.groupCount >= 1) {
        final fileId = match.group(1);
        return 'https://lh3.googleusercontent.com/d/$fileId';
      }
    } else if (trimmed.contains('drive.google.com/open?id=')) {
      final regExp = RegExp(r'id=([a-zA-Z0-9_-]+)');
      final match = regExp.firstMatch(trimmed);
      if (match != null && match.groupCount >= 1) {
        final fileId = match.group(1);
        return 'https://lh3.googleusercontent.com/d/$fileId';
      }
    } else if (trimmed.contains('drive.google.com/uc?')) {
      final regExp = RegExp(r'id=([a-zA-Z0-9_-]+)');
      final match = regExp.firstMatch(trimmed);
      if (match != null && match.groupCount >= 1) {
        final fileId = match.group(1);
        return 'https://lh3.googleusercontent.com/d/$fileId';
      }
    }

    // Convert Dropbox link to raw direct image link
    // e.g. https://www.dropbox.com/s/xyz/photo.png?dl=0 -> https://www.dropbox.com/s/xyz/photo.png?raw=1
    if (trimmed.contains('dropbox.com')) {
      if (trimmed.endsWith('?dl=0')) {
        return trimmed.replaceAll('?dl=0', '?raw=1');
      } else if (!trimmed.contains('?raw=1')) {
        return '$trimmed?raw=1';
      }
    }

    // Ensure http:// or https:// prefix
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return 'https://$trimmed';
    }

    return trimmed;
  }

  /// Asynchronously resolves an e-commerce or webpage URL to its direct image URL
  /// (Extracts og:image or twitter:image metadata tags from webpage HTML)
  static Future<String?> resolveWebpageImage(String rawUrl) async {
    final formatted = format(rawUrl);
    if (formatted == null) return null;

    final lower = formatted.toLowerCase();
    // If it's already a direct image extension, return as-is
    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.contains('googleusercontent.com/d/') ||
        lower.contains('wp-content/uploads/')) {
      return formatted;
    }

    try {
      final client = HttpClient();
      final uri = Uri.parse(formatted);
      final request = await client.getUrl(uri);
      request.followRedirects = true;
      request.headers.set('User-Agent',
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36');

      final response = await request.close();
      if (response.statusCode == 200) {
        final html = await response.transform(utf8.decoder).join();
        client.close();

        // Search for og:image meta tag
        final ogReg1 = RegExp(
            '<meta[^>]+property=["\']og:image["\'][^>]+content=["\']([^"\']+)["\']',
            caseSensitive: false);
        final ogReg2 = RegExp(
            '<meta[^>]+content=["\']([^"\']+)["\'][^>]+property=["\']og:image["\']',
            caseSensitive: false);

        var match = ogReg1.firstMatch(html) ?? ogReg2.firstMatch(html);
        if (match != null && match.group(1) != null) {
          return format(match.group(1)!);
        }

        // Search for twitter:image meta tag
        final twReg1 = RegExp(
            '<meta[^>]+name=["\']twitter:image["\'][^>]+content=["\']([^"\']+)["\']',
            caseSensitive: false);
        final twReg2 = RegExp(
            '<meta[^>]+content=["\']([^"\']+)["\'][^>]+name=["\']twitter:image["\']',
            caseSensitive: false);

        match = twReg1.firstMatch(html) ?? twReg2.firstMatch(html);
        if (match != null && match.group(1) != null) {
          return format(match.group(1)!);
        }
      } else {
        client.close();
      }
    } catch (e) {
      if (kDebugMode) {
        print('ImageUrlFormatter error resolving webpage image: $e');
      }
    }

    return formatted;
  }
}
