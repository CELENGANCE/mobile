import 'package:flutter/material.dart';

import 'dashboard_screen.dart';

class FinancialProfileScreen extends StatefulWidget {
  final String name;

  final String goal;

  final String price;

  final String duration;

  const FinancialProfileScreen({
    super.key,

    required this.name,

    required this.goal,

    required this.price,

    required this.duration,
  });

  @override
  State<FinancialProfileScreen> createState() => _FinancialProfileScreenState();
}

class _FinancialProfileScreenState extends State<FinancialProfileScreen> {
  final TextEditingController incomeController = TextEditingController();

  final TextEditingController dailyController = TextEditingController();

  final TextEditingController biggestController = TextEditingController();

  final TextEditingController habitController = TextEditingController();

  void submitProfile() {
    Navigator.pushReplacement(
      context,

      MaterialPageRoute(
        builder: (context) => DashboardScreen(
          name: widget.name,

          goal: widget.goal,

          price: widget.price,

          duration: widget.duration,

          income: incomeController.text,

          daily: dailyController.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topRight,

            radius: 1.2,

            colors: [Color(0xffffe3ef), Colors.white],
          ),
        ),

        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text(
                  "Your Financial\nProfile is Ready",

                  style: TextStyle(
                    fontSize: 32,

                    fontWeight: FontWeight.bold,

                    color: Color(0xff063B1E),
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  "AI has analyzed your goal and financial habits",

                  style: TextStyle(color: Colors.grey.shade600),
                ),

                const SizedBox(height: 30),

                Container(
                  width: double.infinity,

                  padding: const EdgeInsets.all(24),

                  decoration: BoxDecoration(
                    color: const Color(0xff063B1E),

                    borderRadius: BorderRadius.circular(24),

                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),

                        blurRadius: 20,

                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),

                  child: Column(
                    children: [
                      const Text(
                        "Financial Health Score",

                        style: TextStyle(color: Colors.white70),
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        "82",

                        style: TextStyle(
                          fontSize: 55,

                          fontWeight: FontWeight.bold,

                          color: Colors.white,
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,

                          vertical: 6,
                        ),

                        decoration: BoxDecoration(
                          color: Colors.green.shade200,

                          borderRadius: BorderRadius.circular(20),
                        ),

                        child: const Text("Excellent"),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                const Text(
                  "AI Analysis",

                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 15),

                _AnalysisCard(
                  icon: Icons.savings,

                  title: "Saving Potential",

                  desc: "Your goal has a realistic saving plan",
                ),

                _AnalysisCard(
                  icon: Icons.analytics,

                  title: "Spending Habit",

                  desc: "AI detected your spending pattern",
                ),

                _AnalysisCard(
                  icon: Icons.flag,

                  title: "Goal Feasibility",

                  desc: "Your target can be achieved",
                ),

                const SizedBox(height: 30),

                const Text(
                  "Tell us more",

                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 15),

                _input(controller: incomeController, label: "Income per month"),

                const SizedBox(height: 12),

                _input(controller: dailyController, label: "Daily expense"),

                const SizedBox(height: 12),

                _input(controller: biggestController, label: "Biggest expense"),

                const SizedBox(height: 12),

                _input(controller: habitController, label: "Consumption habit"),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,

                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff063B1E),

                      foregroundColor: Colors.white,

                      padding: const EdgeInsets.symmetric(vertical: 16),

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),

                    onPressed: submitProfile,

                    child: const Text("Continue to Dashboard"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,

    required String label,
  }) {
    return TextField(
      controller: controller,

      decoration: InputDecoration(
        labelText: label,

        prefixIcon: const Icon(Icons.edit_outlined),

        filled: true,

        fillColor: Colors.white,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),

          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _AnalysisCard extends StatelessWidget {
  final IconData icon;

  final String title;

  final String desc;

  const _AnalysisCard({
    required this.icon,

    required this.title,

    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(18),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),

      child: Row(
        children: [
          Icon(icon, color: const Color(0xff063B1E)),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                Text(desc, style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
