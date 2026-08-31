import 'package:flutter/material.dart';
import '../models/invoice.dart';
import '../providers/app_store.dart';
import '../utils/currency_formatter.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/pie_chart_widget.dart';
import 'invoice_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final AppStore store;

  const DashboardScreen({
    super.key,
    required this.store,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int? _selectedYear = 2026; // null means "All Years"
  bool _pieBySupplier = true; // true: By Supplier, false: By Category

  static const _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final allInvoices = widget.store.invoices;

        // Available years
        final yearsSet = <int>{2026, 2025};
        for (var inv in allInvoices) {
          yearsSet.add(inv.invoiceDate.year);
        }
        final availableYears = yearsSet.toList()..sort((a, b) => b.compareTo(a));

        // Filter invoices by selected year
        final filteredInvoices = allInvoices.where((inv) {
          if (_selectedYear == null) return true;
          return inv.invoiceDate.year == _selectedYear;
        }).toList();

        // Summary calculations
        final totalSpend =
            filteredInvoices.fold(0.0, (sum, inv) => sum + inv.totalAmount);
        final totalInvoicesCount = filteredInvoices.length;

        // Top Supplier calculation
        final supplierSpendMap = <String, double>{};
        final supplierInvoiceCountMap = <String, int>{};

        for (final inv in filteredInvoices) {
          final supName =
              widget.store.getSupplierById(inv.supplierId)?.name ?? 'Unassigned';
          supplierSpendMap[supName] =
              (supplierSpendMap[supName] ?? 0.0) + inv.totalAmount;
          supplierInvoiceCountMap[supName] =
              (supplierInvoiceCountMap[supName] ?? 0) + 1;
        }

        String topSupplier = 'None';
        double topSpend = 0.0;
        supplierSpendMap.forEach((sup, spend) {
          if (spend > topSpend) {
            topSpend = spend;
            topSupplier = sup;
          }
        });

        // Monthly Spend Map (1..12)
        final monthlySpendMap = <int, double>{};
        for (int m = 1; m <= 12; m++) {
          monthlySpendMap[m] = 0.0;
        }
        for (final inv in filteredInvoices) {
          final m = inv.invoiceDate.month;
          monthlySpendMap[m] = (monthlySpendMap[m] ?? 0.0) + inv.totalAmount;
        }

        // Category Spend Map
        final categorySpendMap = <String, double>{};
        for (final inv in filteredInvoices) {
          for (final item in inv.items) {
            final catName =
                widget.store.getCategoryById(item.categoryId)?.name ??
                    'Uncategorized';
            categorySpendMap[catName] =
                (categorySpendMap[catName] ?? 0.0) + item.subtotal;
          }
        }

        // Report Table Rows: (Month, Supplier, Total Spent, Invoice Count)
        final reportRows = <_ReportRowData>[];
        final monthSupplierGroupMap = <String, List<InvoiceHeader>>{};

        for (final inv in filteredInvoices) {
          final supName =
              widget.store.getSupplierById(inv.supplierId)?.name ?? 'Unassigned';
          final key = '${inv.invoiceDate.month}_$supName';
          monthSupplierGroupMap.putIfAbsent(key, () => []).add(inv);
        }

        monthSupplierGroupMap.forEach((key, invList) {
          final parts = key.split('_');
          final monthNum = int.parse(parts[0]);
          final supName = parts.sublist(1).join('_');
          final spent = invList.fold(0.0, (s, i) => s + i.totalAmount);

          reportRows.add(
            _ReportRowData(
              monthNum: monthNum,
              supplierName: supName,
              totalSpent: spent,
              invoiceCount: invList.length,
              invoices: invList,
            ),
          );
        });

        reportRows.sort((a, b) => b.monthNum.compareTo(a.monthNum));

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Dashboard & Reports',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              await widget.store.loadFromGoogleSheets();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Filter Bar: Year Selection
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Filter Period:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.teal.shade300),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int?>(
                          value: _selectedYear,
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('All Years'),
                            ),
                            ...availableYears.map((yr) => DropdownMenuItem<int?>(
                                  value: yr,
                                  child: Text('Year $yr'),
                                )),
                          ],
                          onChanged: (val) {
                            setState(() {
                              _selectedYear = val;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 3 Summary Cards
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        'Total Spend',
                        CurrencyFormatter.formatKHR(totalSpend),
                        Icons.payments,
                        Colors.teal,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'Invoices',
                        totalInvoicesCount.toString(),
                        Icons.receipt,
                        Colors.indigo,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildSummaryCard(
                        'Top Supplier',
                        topSupplier,
                        Icons.store,
                        Colors.orange.shade800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Bar Chart Card: Monthly Spend
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Monthly Spend Trend (KHR)',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _selectedYear != null
                                  ? 'Year $_selectedYear'
                                  : 'All Time',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        MonthlySpendBarChart(monthlyData: monthlySpendMap),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Pie Chart Card: Share by Supplier vs Category
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _pieBySupplier
                                  ? 'Spend Share by Supplier'
                                  : 'Spend Share by Category',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _pieBySupplier = !_pieBySupplier;
                                });
                              },
                              icon: const Icon(Icons.swap_horiz, size: 18),
                              label: Text(_pieBySupplier
                                  ? 'By Category'
                                  : 'By Supplier'),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        SpendPieChart(
                          data: _pieBySupplier
                              ? supplierSpendMap
                              : categorySpendMap,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Report Table Section
                Row(
                  children: [
                    const Icon(Icons.table_chart, color: Colors.teal),
                    const SizedBox(width: 8),
                    const Text(
                      'Detailed Purchase Spend Report',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                _buildReportTable(context, reportRows),
              ],
            ),
          ),
        ),
      );
      },
    );
  }

  Widget _buildReportTable(
      BuildContext context, List<_ReportRowData> reportRows) {
    if (reportRows.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text('No report data for this period.'),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(
                label: Text('Month',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('Supplier',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('Total Spent',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('Invoices',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('Action',
                    style: TextStyle(fontWeight: FontWeight.bold))),
          ],
          rows: reportRows.map((row) {
            return DataRow(
              cells: [
                DataCell(Text(_monthNames[row.monthNum - 1])),
                DataCell(Text(row.supplierName)),
                DataCell(
                  Text(
                    CurrencyFormatter.formatKHR(row.totalSpent),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                ),
                DataCell(Text(row.invoiceCount.toString())),
                DataCell(
                  IconButton(
                    icon: const Icon(Icons.visibility,
                        size: 20, color: Colors.teal),
                    onPressed: () {
                      if (row.invoices.isNotEmpty) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (ctx) => InvoiceDetailScreen(
                              invoice: row.invoices.first,
                              store: widget.store,
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: color.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportRowData {
  final int monthNum;
  final String supplierName;
  final double totalSpent;
  final int invoiceCount;
  final List<InvoiceHeader> invoices;

  _ReportRowData({
    required this.monthNum,
    required this.supplierName,
    required this.totalSpent,
    required this.invoiceCount,
    required this.invoices,
  });
}
