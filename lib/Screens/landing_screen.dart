import 'package:flutter/material.dart';

import 'login_screen.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF7FAF7),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,

                        height: 36,

                        decoration: BoxDecoration(
                          color: const Color(0xff063B1E),

                          borderRadius: BorderRadius.circular(12),
                        ),

                        child: const Icon(
                          Icons.star,

                          color: Colors.white,

                          size: 18,
                        ),
                      ),

                      const SizedBox(width: 10),

                      const Text(
                        "Celengance",

                        style: TextStyle(
                          fontSize: 18,

                          fontWeight: FontWeight.bold,

                          color: Color(0xff063B1E),
                        ),
                      ),
                    ],
                  ),

                  IconButton(onPressed: () {}, icon: const Icon(Icons.menu)),
                ],
              ),

              const SizedBox(height: 60),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,

                  vertical: 8,
                ),

                decoration: BoxDecoration(
                  color: const Color(0xffE4F1E6),

                  borderRadius: BorderRadius.circular(20),
                ),

                child: const Text(
                  "AI-Powered Financial Assistant",

                  style: TextStyle(color: Color(0xff39734B), fontSize: 13),
                ),
              ),

              const SizedBox(height: 25),

              const Text(
                "Your Intelligent\nFinancial Companion",

                style: TextStyle(
                  fontSize: 38,

                  height: 1.1,

                  fontWeight: FontWeight.bold,

                  color: Color(0xff063B1E),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Analyze your financial habits,\n"
                "create smarter strategies,\n"
                "and achieve your goals with AI guidance.",

                style: TextStyle(fontSize: 15, height: 1.5, color: Colors.grey),
              ),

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

                  onPressed: () {
                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },

                  child: const Text("Start Planning →"),
                ),
              ),

              const SizedBox(height: 40),

              Container(
                padding: const EdgeInsets.all(24),

                decoration: BoxDecoration(
                  color: Colors.white,

                  borderRadius: BorderRadius.circular(28),

                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),

                      blurRadius: 20,
                    ),
                  ],
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text(
                      "Financial Health",

                      style: TextStyle(color: Colors.grey),
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        const Text(
                          "82",

                          style: TextStyle(
                            fontSize: 42,

                            fontWeight: FontWeight.bold,

                            color: Color(0xff063B1E),
                          ),
                        ),

                        const SizedBox(width: 10),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,

                            vertical: 5,
                          ),

                          decoration: BoxDecoration(
                            color: Colors.green.shade100,

                            borderRadius: BorderRadius.circular(20),
                          ),

                          child: const Text("Excellent"),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,

                      children: const [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text("Income"),

                            Text(
                              "Rp12.5M",

                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),

                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text("Saving"),

                            Text(
                              "Rp4.2M",

                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 35),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: const [
                  _StatItem(number: "10K+", label: "Goals"),

                  _StatItem(number: "95%", label: "Satisfied"),

                  _StatItem(number: "24/7", label: "AI Help"),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String number;

  final String label;

  const _StatItem({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          number,

          style: const TextStyle(
            fontSize: 22,

            fontWeight: FontWeight.bold,

            color: Color(0xff063B1E),
          ),
        ),

        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }
}
