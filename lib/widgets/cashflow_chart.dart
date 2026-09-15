import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class CashflowChart extends StatelessWidget {
  final Map<String, int> data;

  const CashflowChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(child: Text("Belum ada transaksi"));
    }

    return SizedBox(
      height: 220,

      child: PieChart(
        PieChartData(
          sections: data.entries.map((item) {
            return PieChartSectionData(
              value: item.value.toDouble(),

              title: item.key,

              radius: 80,
            );
          }).toList(),
        ),
      ),
    );
  }
}
