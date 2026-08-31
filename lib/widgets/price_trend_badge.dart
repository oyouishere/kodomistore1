import 'package:flutter/material.dart';
import '../models/product.dart';

class PriceTrendBadge extends StatelessWidget {
  final PriceTrend trend;
  final bool compact;

  const PriceTrendBadge({
    super.key,
    required this.trend,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    switch (trend) {
      case PriceTrend.up:
        bg = Colors.red.shade100;
        fg = Colors.red.shade900;
        break;
      case PriceTrend.down:
        bg = Colors.green.shade100;
        fg = Colors.green.shade900;
        break;
      case PriceTrend.same:
      case PriceTrend.none:
        bg = Colors.grey.shade200;
        fg = Colors.grey.shade800;
        break;
    }

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          trend.symbol,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            trend.symbol,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            trend.label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
