import 'package:flutter/material.dart';

import 'goal_input_screen.dart';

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
      backgroundColor: const Color(0xffF7FAF7),

      body: SafeArea(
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

              const SizedBox(height: 35),

              const Text(
                "Create Account",

                style: TextStyle(
                  fontSize: 34,

                  fontWeight: FontWeight.bold,

                  color: Color(0xff063B1E),
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                "Start your journey to\nbetter financial management",

                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),

              const SizedBox(height: 40),

              _inputLabel("Full Name"),

              TextField(
                controller: nameController,

                decoration: _inputDecoration("Enter your name"),
              ),

              const SizedBox(height: 20),

              _inputLabel("Email"),

              TextField(
                controller: emailController,

                decoration: _inputDecoration("Enter your email"),
              ),

              const SizedBox(height: 20),

              _inputLabel("Password"),

              TextField(
                controller: passwordController,

                obscureText: true,

                decoration: _inputDecoration("Create password"),
              ),

              const SizedBox(height: 35),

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
      ),
    );
  }

  Widget _inputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),

      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,

      filled: true,

      fillColor: Colors.white,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),

        borderSide: BorderSide.none,
      ),
    );
  }
}
