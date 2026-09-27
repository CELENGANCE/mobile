import 'package:flutter/material.dart';

import 'goal_input_screen.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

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
                IconButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },

                  icon: const Icon(Icons.arrow_back),
                ),

                const SizedBox(height: 20),

                Center(
                  child: Container(
                    width: 60,

                    height: 60,

                    decoration: BoxDecoration(
                      color: const Color(0xff063B1E),

                      borderRadius: BorderRadius.circular(20),
                    ),

                    child: const Icon(
                      Icons.star,

                      color: Colors.white,

                      size: 30,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                const Center(
                  child: Text(
                    "Create Account",

                    style: TextStyle(
                      fontSize: 32,

                      fontWeight: FontWeight.bold,

                      color: Color(0xff063B1E),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                const Center(
                  child: Text(
                    "Start your journey to\nbetter financial management",

                    textAlign: TextAlign.center,

                    style: TextStyle(color: Colors.grey, fontSize: 15),
                  ),
                ),

                const SizedBox(height: 35),

                Container(
                  padding: const EdgeInsets.all(20),

                  decoration: BoxDecoration(
                    color: Colors.white,

                    borderRadius: BorderRadius.circular(26),

                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),

                        blurRadius: 20,

                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      _field("Full Name", nameController, Icons.person_outline),

                      _field("Email", emailController, Icons.email_outlined),

                      _field(
                        "Password",

                        passwordController,

                        Icons.lock_outline,

                        password: true,
                      ),

                      const SizedBox(height: 15),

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
                            Navigator.pushReplacement(
                              context,

                              MaterialPageRoute(
                                builder: (context) => const GoalInputScreen(),
                              ),
                            );
                          },

                          child: const Text("Create Account"),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,

                    children: [
                      const Text("Already have an account? "),

                      GestureDetector(
                        onTap: () {
                          Navigator.pushReplacement(
                            context,

                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        },

                        child: const Text(
                          "Login",

                          style: TextStyle(
                            color: Color(0xff063B1E),

                            fontWeight: FontWeight.bold,
                          ),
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

    bool password = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: TextField(
        controller: controller,

        obscureText: password,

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
