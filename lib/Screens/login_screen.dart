import 'package:flutter/material.dart';

import 'goal_input_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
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
                // BACK BUTTON

                IconButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },

                  icon: const Icon(Icons.arrow_back),
                ),

                const SizedBox(height: 20),

                // LOGO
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
                    "Welcome Back",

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
                    "Login to continue your\nfinancial journey",

                    textAlign: TextAlign.center,

                    style: TextStyle(color: Colors.grey, fontSize: 15),
                  ),
                ),

                const SizedBox(height: 35),

                // FORM CARD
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
                      const Text(
                        "Email",

                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 8),

                      TextField(
                        controller: emailController,

                        decoration: InputDecoration(
                          hintText: "Enter your email",

                          prefixIcon: const Icon(Icons.email_outlined),

                          filled: true,

                          fillColor: const Color(0xffF7FAF7),

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),

                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        "Password",

                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 8),

                      TextField(
                        controller: passwordController,

                        obscureText: true,

                        decoration: InputDecoration(
                          hintText: "Enter your password",

                          prefixIcon: const Icon(Icons.lock_outline),

                          suffixIcon: const Icon(Icons.visibility_off),

                          filled: true,

                          fillColor: const Color(0xffF7FAF7),

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),

                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Align(
                        alignment: Alignment.centerRight,

                        child: Text(
                          "Forgot Password?",

                          style: TextStyle(
                            color: Colors.green.shade700,

                            fontWeight: FontWeight.bold,

                            fontSize: 13,
                          ),
                        ),
                      ),

                      const SizedBox(height: 25),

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

                          child: const Text("Sign In"),
                        ),
                      ),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(child: Divider(color: Colors.grey.shade300)),

                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),

                            child: Text(
                              "or",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),

                          Expanded(child: Divider(color: Colors.grey.shade300)),
                        ],
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,

                        child: OutlinedButton.icon(
                          onPressed: () {},

                          icon: const Icon(Icons.g_mobiledata, size: 28),

                          label: const Text("Continue with Google"),

                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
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
                      const Text("Don't have an account? "),

                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,

                            MaterialPageRoute(
                              builder: (context) => const SignupScreen(),
                            ),
                          );
                        },

                        child: const Text(
                          "Sign Up",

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
}
