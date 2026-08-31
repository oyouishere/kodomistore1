import 'package:flutter/material.dart';
import '../utils/image_url_formatter.dart';

class ProductImageView extends StatefulWidget {
  final String? photoUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double borderRadius;
  final double fallbackIconSize;

  const ProductImageView({
    super.key,
    required this.photoUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 8.0,
    this.fallbackIconSize = 32.0,
  });

  @override
  State<ProductImageView> createState() => _ProductImageViewState();
}

class _ProductImageViewState extends State<ProductImageView> {
  String? _resolvedUrl;
  bool _isResolving = false;

  @override
  void initState() {
    super.initState();
    _resolveUrl();
  }

  @override
  void didUpdateWidget(covariant ProductImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoUrl != widget.photoUrl) {
      _resolveUrl();
    }
  }

  void _resolveUrl() async {
    final raw = widget.photoUrl;
    if (raw == null || raw.trim().isEmpty) {
      if (mounted) {
        setState(() {
          _resolvedUrl = null;
          _isResolving = false;
        });
      }
      return;
    }

    final initialFormat = ImageUrlFormatter.format(raw);

    // If it's already formatted as a direct image extension, set immediately
    final lower = (initialFormat ?? '').toLowerCase();
    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.contains('googleusercontent.com/d/') ||
        lower.contains('wp-content/uploads/')) {
      if (mounted) {
        setState(() {
          _resolvedUrl = initialFormat;
          _isResolving = false;
        });
      }
      return;
    }

    // Otherwise, resolve webpage metadata in background
    if (mounted) {
      setState(() {
        _resolvedUrl = initialFormat;
        _isResolving = true;
      });
    }

    final resolved = await ImageUrlFormatter.resolveWebpageImage(raw);

    if (mounted) {
      setState(() {
        _resolvedUrl = resolved;
        _isResolving = false;
      });
    }
  }

  Widget _buildFallback() {
    return Container(
      width: widget.width,
      height: widget.height,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(widget.borderRadius),
      ),
      child: Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: widget.fallbackIconSize,
          color: Colors.teal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_resolvedUrl == null || _resolvedUrl!.isEmpty) {
      return _buildFallback();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Image.network(
          _resolvedUrl!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          loadingBuilder: (context, child, progress) {
            if (progress == null && !_isResolving) return child;
            return Stack(
              alignment: Alignment.center,
              children: [
                if (child != null) child,
                Container(
                  color: child == null ? Colors.grey.shade100 : Colors.black12,
                  child: const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              ],
            );
          },
          errorBuilder: (context, error, stackTrace) => _buildFallback(),
        ),
      ),
    );
  }
}
