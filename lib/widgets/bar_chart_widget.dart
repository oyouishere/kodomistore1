import 'package:flutter/material.dart';
import '../utils/currency_formatter.dart';

class MonthlySpendBarChart extends StatelessWidget {
  final Map<int, double> monthlyData; // Month 1..12 -> spend amount

  const MonthlySpendBarChart({
    super.key,
    required this.monthlyData,
  });

  static const _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  Widget build(BuildContext context) {
    double maxSpend = 0.0;
    for (var val in monthlyData.values) {
      if (val > maxSpend) maxSpend = val;
    }
    if (maxSpend == 0) maxSpend = 1.0;

    return Container(
      height: 200,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(12, (index) {
          final monthNum = index + 1;
          final spend = monthlyData[monthNum] ?? 0.0;
          final heightFactor = spend / maxSpend;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (spend > 0)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        CurrencyFormatter.formatKHR(spend),
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                    ),
                  const SizedBox(height: 4),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: (heightFactor * 120).clamp(4.0, 120.0),
                    decoration: BoxDecoration(
                      color: spend > 0 ? Colors.teal.shade600 : Colors.grey.shade300,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _monthNames[index],
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
