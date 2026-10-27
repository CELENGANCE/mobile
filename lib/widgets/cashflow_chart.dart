import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class CashflowChart extends StatelessWidget {
  final Map<String, int> data;

  const CashflowChart({super.key, required this.data});

  final List<Color> chartColors = const [
    Color(0xff063B1E),
    Color(0xff4CAF50),
    Color(0xff8BC34A),
    Color(0xffFFC107),
    Color(0xffFF7043),
  ];

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox(
        height: 200,

        child: Center(child: Text("Belum ada transaksi")),
      );
    }

    final total = totalValue();

    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          children: [
            SizedBox(
              height: constraints.maxWidth < 400 ? 190 : 220,

              child: PieChart(
                PieChartData(
                  sectionsSpace: 3,

                  centerSpaceRadius: constraints.maxWidth < 400 ? 35 : 45,

                  sections: data.entries.map((item) {
                    int index = data.keys.toList().indexOf(item.key);

                    double percentage = total == 0
                        ? 0
                        : (item.value / total) * 100;

                    return PieChartSectionData(
                      value: item.value.toDouble(),

                      title: "${percentage.toStringAsFixed(0)}%",

                      radius: constraints.maxWidth < 400 ? 55 : 70,

                      titleStyle: const TextStyle(
                        color: Colors.white,

                        fontWeight: FontWeight.bold,

                        fontSize: 12,
                      ),

                      color: chartColors[index % chartColors.length],
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 20),

            Wrap(
              alignment: WrapAlignment.center,

              spacing: 12,

              runSpacing: 10,

              children: data.entries.map((item) {
                int index = data.keys.toList().indexOf(item.key);

                return Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Container(
                      width: 10,

                      height: 10,

                      decoration: BoxDecoration(
                        shape: BoxShape.circle,

                        color: chartColors[index % chartColors.length],
                      ),
                    ),

                    const SizedBox(width: 6),

                    Text(item.key, style: const TextStyle(fontSize: 12)),
                  ],
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  double totalValue() {
    double total = 0;

    for (var value in data.values) {
      total += value;
    }

    return total;
  }
}
