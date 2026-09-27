import 'package:flutter/material.dart';

import 'ai_analysis_screen.dart';

class GoalInputScreen extends StatefulWidget {
  const GoalInputScreen({super.key});

  @override
  State<GoalInputScreen> createState() => _GoalInputScreenState();
}

class _GoalInputScreenState extends State<GoalInputScreen> {
  final TextEditingController _nameController = TextEditingController();

  final TextEditingController _goalController = TextEditingController();

  final TextEditingController _priceController = TextEditingController();

  final TextEditingController _durationController = TextEditingController();

  void _submitGoal() {
    Navigator.push(
      context,

      MaterialPageRoute(
        builder: (context) => AIAnalysisScreen(
          name: _nameController.text,

          goal: _goalController.text,

          price: _priceController.text,

          duration: _durationController.text,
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
            padding: const EdgeInsets.all(24),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Row(
                  children: [
                    Container(
                      width: 42,

                      height: 42,

                      decoration: BoxDecoration(
                        color: const Color(0xff063B1E),

                        borderRadius: BorderRadius.circular(14),
                      ),

                      child: const Icon(Icons.star, color: Colors.white),
                    ),

                    const SizedBox(width: 12),

                    const Text(
                      "Celengance",

                      style: TextStyle(
                        fontSize: 20,

                        fontWeight: FontWeight.bold,

                        color: Color(0xff063B1E),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 35),

                Container(
                  padding: const EdgeInsets.all(20),

                  decoration: BoxDecoration(
                    color: Colors.white,

                    borderRadius: BorderRadius.circular(26),

                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.05),

                        blurRadius: 20,
                      ),
                    ],
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        "Step 1 of 3",

                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),

                      const SizedBox(height: 12),

                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),

                        child: const LinearProgressIndicator(
                          value: 0.33,

                          minHeight: 8,

                          backgroundColor: Color(0xffE8EFEA),

                          color: Color(0xff063B1E),
                        ),
                      ),

                      const SizedBox(height: 30),

                      const Text(
                        "Let's define your\nfinancial goal",

                        style: TextStyle(
                          fontSize: 28,

                          height: 1.1,

                          fontWeight: FontWeight.bold,

                          color: Color(0xff063B1E),
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        "Tell us what you want to achieve\n"
                        "and AI will help plan your journey.",

                        style: TextStyle(color: Colors.grey, height: 1.5),
                      ),

                      const SizedBox(height: 28),

                      _field(
                        "Your Name",

                        _nameController,

                        Icons.person_outline,
                      ),

                      _field(
                        "Financial Goal",

                        _goalController,

                        Icons.flag_outlined,
                      ),

                      _field(
                        "Target Amount",

                        _priceController,

                        Icons.payments_outlined,

                        number: true,
                      ),

                      _field(
                        "Saving Duration (months)",

                        _durationController,

                        Icons.calendar_month_outlined,

                        number: true,
                      ),

                      const SizedBox(height: 10),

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

                          onPressed: _submitGoal,

                          child: const Text("Continue →"),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String hint,

    TextEditingController controller,

    IconData icon, {

    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: TextField(
        controller: controller,

        keyboardType: number ? TextInputType.number : TextInputType.text,

        decoration: InputDecoration(
          hintText: hint,

          prefixIcon: Icon(icon),

          filled: true,

          fillColor: const Color(0xffF7FAF7),

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),

            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
