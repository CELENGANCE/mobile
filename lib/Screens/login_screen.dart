import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import 'dashboard_screen.dart';
import 'goal_input_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  String? error;
  bool loading = false;
  bool signIn = true;

  Future<void> submit() async {
    if (!signIn && nameController.text.trim().isEmpty) {
      setState(() => error = 'Please enter your name');
      return;
    }
    if (emailController.text.trim().isEmpty || passwordController.text.isEmpty) {
      setState(() => error = 'Please enter your email and password');
      return;
    }

    setState(() { loading = true; error = null; });
    try {
      final onboardingCompleted = signIn
          ? await ApiService.login(
              emailController.text.trim(),
              passwordController.text,
            )
          : await ApiService.register(
              name: nameController.text.trim(),
              email: emailController.text.trim(),
              password: passwordController.text,
            );
      final loginName = nameController.text.trim().isNotEmpty
          ? nameController.text.trim()
          : 'Celengance';
      final token = await ApiService.readToken();
      ref.read(authProvider.notifier).setAuth(
        token: token ?? '',
        name: loginName,
        onboardingCompleted: onboardingCompleted,
      );
      await ref.read(transactionsProvider.notifier).loadFromApi();
      await ref.read(goalsProvider.notifier).loadFromApi();
      if (!mounted) return;
      final destination = onboardingCompleted
          ? DashboardScreen(
              name: loginName,
              goal: 'Dashboard',
              price: '0',
              duration: '1',
              income: '0',
              daily: '0',
            )
          : const GoalInputScreen();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => destination),
      );
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void openDemo() {
    const demoName = 'Pengguna Demo';
    ref.read(authProvider.notifier).setAuth(
      token: '',
      name: demoName,
      onboardingCompleted: true,
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const DashboardScreen(
          name: demoName,
          goal: 'Dashboard',
          price: '0',
          duration: '1',
          income: '0',
          daily: '0',
          localDemo: true,
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF0A280F);
    const paleGreen = Color(0xFFE8EFEB);
    return Scaffold(
      backgroundColor: paleGreen,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 52),
                child: Column(children: [
                  const SizedBox(height: 28),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(width: 30, height: 30, decoration: const BoxDecoration(color: forest, shape: BoxShape.circle), child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 19)),
                    const SizedBox(width: 8),
                    const Text('Celengance', style: TextStyle(color: forest, fontSize: 15, fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 25),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(21, 22, 21, 21),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), borderRadius: BorderRadius.circular(21), boxShadow: const [BoxShadow(color: Color(0x16063B20), blurRadius: 22, offset: Offset(0, 12))]),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(signIn ? 'Welcome Back' : 'Create an Account', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF19231D))),
                      const SizedBox(height: 7),
                      Text(signIn ? 'Welcome Back, Please enter Your Details' : 'Enter your details below to create your account', textAlign: TextAlign.center, style: const TextStyle(fontSize: 8.5, color: Color(0xFF9BA29D))),
                      const SizedBox(height: 18),
                      Container(height: 30, padding: const EdgeInsets.all(2), decoration: BoxDecoration(color: const Color(0xFFEFF2F0), borderRadius: BorderRadius.circular(16)), child: Row(children: [
                        _modeButton('Sign In', signIn, () => setState(() { signIn = true; error = null; })),
                        _modeButton('Sign Up', !signIn, () => setState(() { signIn = false; error = null; })),
                      ])),
                      const SizedBox(height: 12),
                      if (!signIn) ...[
                        _field(nameController, 'Full Name', Icons.person_outline_rounded, false),
                        const SizedBox(height: 10),
                      ],
                      _field(emailController, 'Email Address', Icons.mail_outline_rounded, false),
                      const SizedBox(height: 10),
                      _field(passwordController, 'Password', Icons.lock_outline_rounded, true),
                      if (error != null) Padding(padding: const EdgeInsets.only(top: 9), child: Text(error!, style: const TextStyle(fontSize: 10, color: Color(0xFFD95B74)))),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 34,
                        child: FilledButton(
                          onPressed: loading ? null : submit,
                          style: FilledButton.styleFrom(backgroundColor: forest, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                          child: Text(loading ? 'Memproses...' : signIn ? 'Continue' : 'Create Account', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: loading ? null : openDemo,
                        icon: const Icon(Icons.visibility_outlined, size: 15),
                        label: const Text('Masuk sebagai Demo', style: TextStyle(fontSize: 10)),
                        style: TextButton.styleFrom(foregroundColor: forest),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeButton(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: active ? BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 4)]) : null,
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(fontSize: 8.5, color: active ? const Color(0xFF1C261F) : const Color(0xFF9BA29D), fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String hint, IconData icon, bool obscure) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: hint.startsWith('Email') ? TextInputType.emailAddress : TextInputType.text,
      style: const TextStyle(fontSize: 9),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 9, color: Color(0xFF9BA29D)),
        prefixIcon: Icon(icon, size: 16, color: const Color(0xFF5A645D)),
        suffixIcon: obscure ? const Icon(Icons.visibility_outlined, size: 15, color: Color(0xFF5A645D)) : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Color(0xFFD5DAD6))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Color(0xFFD5DAD6))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Color(0xFF397D58))),
      ),
    );
  }
}