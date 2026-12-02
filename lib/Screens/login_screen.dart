import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import 'dashboard_screen.dart';
import 'goal_input_screen.dart';
import 'terms_dialog.dart';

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
  bool obscurePassword = true;
  bool termsAccepted = false;

  Future<void> submit() async {
    if (!signIn && !termsAccepted) {
      setState(() => error = 'Setujui Syarat dan Ketentuan serta Kebijakan Privasi untuk membuat akun.');
      return;
    }
    if (!signIn && nameController.text.trim().isEmpty) {
      setState(() => error = 'Please enter your name');
      return;
    }

    if (emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      setState(() => error = 'Please enter your email and password');
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final authResult = signIn
          ? await ApiService.login(
              emailController.text.trim(),
              passwordController.text,
            )
          : await ApiService.register(
              name: nameController.text.trim(),
              email: emailController.text.trim(),
              password: passwordController.text,
            );

      final loginName = authResult.name.trim().isNotEmpty
          ? authResult.name.trim()
          : nameController.text.trim().isNotEmpty
          ? nameController.text.trim()
          : 'Celengance';

      final token = await ApiService.readToken();

      ref
          .read(authProvider.notifier)
          .setAuth(
            token: token ?? '',
            name: loginName,
            onboardingCompleted: authResult.onboardingCompleted,
          );

      await ref.read(transactionsProvider.notifier).loadFromApi();
      await ref.read(goalsProvider.notifier).loadFromApi();
      await NotificationService.instance.refresh();

      if (!mounted) return;

      final destination = authResult.onboardingCompleted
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
      if (mounted) {
        setState(() {
          error = exception.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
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
    const background = Color(0xFFF6F8F6);

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          // ============================================================
          // PINK GLOW - TOP RIGHT
          // ============================================================
          Positioned(
            top: -150,
            right: -130,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
              child: Container(
                width: 380,
                height: 380,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color(0xFFF75D80),
                      Color(0x66F75D80),
                      Color(0x00F75D80),
                    ],
                    stops: [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // ============================================================
          // PINK GLOW - BOTTOM LEFT
          // ============================================================
          Positioned(
            bottom: -180,
            left: -150,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(
                width: 420,
                height: 420,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color(0xFFF75D80),
                      Color(0x55F75D80),
                      Color(0x00F75D80),
                    ],
                    stops: [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // ============================================================
          // SUBTLE GREEN GLOW - LEFT CENTER
          // ============================================================
          Positioned(
            top: 260,
            left: -190,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
              child: Container(
                width: 380,
                height: 380,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0x330A280F), Color(0x000A280F)],
                    stops: [0.0, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // ============================================================
          // MAIN CONTENT
          // ============================================================
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 40,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: const BoxDecoration(
                                  color: forest,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Celengance',
                                style: TextStyle(
                                  color: forest,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 28),

                          // ==================================================
                          // AUTH CARD
                          // ==================================================
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  28,
                                  24,
                                  24,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.96),
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x16063B20),
                                      blurRadius: 28,
                                      offset: Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // ========================================
                                    // TITLE
                                    // ========================================
                                    Text(
                                      signIn
                                          ? 'Welcome back'
                                          : 'Create an account',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF19231D),
                                        letterSpacing: -0.2,
                                      ),
                                    ),

                                    const SizedBox(height: 8),

                                    // ========================================
                                    // SUBTITLE
                                    // ========================================
                                    Text(
                                      signIn
                                          ? 'Welcome back, please enter your details'
                                          : 'Enter your details below to create your account',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF9BA29D),
                                        height: 1.35,
                                      ),
                                    ),

                                    const SizedBox(height: 22),

                                    // ========================================
                                    // SIGN IN / SIGN UP SWITCH
                                    // ========================================
                                    Container(
                                      height: 30,
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEFF2F0),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        children: [
                                          _modeButton('Sign In', signIn, () {
                                            setState(() {
                                              signIn = true;
                                              error = null;
                                            });
                                          }),
                                          _modeButton('Sign Up', !signIn, () {
                                            setState(() {
                                              signIn = false;
                                              error = null;
                                              termsAccepted = false;
                                            });
                                          }),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 18),

                                    // ========================================
                                    // NAME
                                    // ========================================
                                    if (!signIn) ...[
                                      _field(
                                        nameController,
                                        'Full Name',
                                        Icons.person_outline_rounded,
                                        false,
                                      ),
                                      const SizedBox(height: 12),
                                    ],

                                    // ========================================
                                    // EMAIL
                                    // ========================================
                                    _field(
                                      emailController,
                                      'Email Address',
                                      Icons.mail_outline_rounded,
                                      false,
                                    ),

                                    const SizedBox(height: 12),

                                    // ========================================
                                    // PASSWORD
                                    // ========================================
                                    _field(
                                      passwordController,
                                      'Password',
                                      Icons.lock_outline_rounded,
                                      true,
                                    ),

                                    if (!signIn) ...[
                                      const SizedBox(height: 12),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: Checkbox(
                                              value: termsAccepted,
                                              activeColor: forest,
                                              onChanged: (value) => setState(() {
                                                termsAccepted = value ?? false;
                                                error = null;
                                              }),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Wrap(
                                              children: [
                                                const Text('Saya telah membaca dan menyetujui ', style: TextStyle(fontSize: 11, height: 1.5)),
                                                GestureDetector(
                                                  onTap: () => showCelenganceTerms(context),
                                                  child: const Text('Syarat dan Ketentuan', style: TextStyle(fontSize: 11, height: 1.5, color: forest, decoration: TextDecoration.underline, fontWeight: FontWeight.w600)),
                                                ),
                                                const Text(' serta ', style: TextStyle(fontSize: 11, height: 1.5)),
                                                GestureDetector(
                                                  onTap: () => showCelenganceTerms(context),
                                                  child: const Text('Kebijakan Privasi', style: TextStyle(fontSize: 11, height: 1.5, color: forest, decoration: TextDecoration.underline, fontWeight: FontWeight.w600)),
                                                ),
                                                const Text(' Celengance.', style: TextStyle(fontSize: 11, height: 1.5)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],

                                    // ========================================
                                    // ERROR
                                    // ========================================
                                    if (error != null) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        error!,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFFD95B74),
                                        ),
                                      ),
                                    ],

                                    const SizedBox(height: 18),

                                    // ========================================
                                    // PRIMARY BUTTON
                                    // ========================================
                                    SizedBox(
                                      height: 48,
                                      child: FilledButton(
                                        onPressed: loading ? null : submit,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: forest,
                                          foregroundColor: Colors.white,
                                          disabledBackgroundColor: forest
                                              .withValues(alpha: 0.55),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        child: loading
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                              )
                                            : Text(
                                                signIn
                                                    ? 'Continue'
                                                    : 'Create account',
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                      ),
                                    ),

                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // SIGN IN / SIGN UP BUTTON
  // ================================================================
  Widget _modeButton(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 30,
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 5,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: active ? const Color(0xFF19231D) : const Color(0xFF9BA29D),
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // TEXT FIELD
  // ================================================================
  Widget _field(
    TextEditingController controller,
    String hint,
    IconData icon,
    bool obscure,
  ) {
    return TextField(
      controller: controller,
      obscureText: obscure ? obscurePassword : false,
      keyboardType: hint.startsWith('Email')
          ? TextInputType.emailAddress
          : TextInputType.text,
      style: const TextStyle(fontSize: 12, color: Color(0xFF19231D)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 11, color: Color(0xFF9BA29D)),
        prefixIcon: Icon(icon, size: 20, color: Color(0xFF5A645D)),
        suffixIcon: obscure
            ? IconButton(
                onPressed: () {
                  setState(() {
                    obscurePassword = !obscurePassword;
                  });
                },
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 19,
                  color: const Color(0xFF5A645D),
                ),
              )
            : null,

        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD5DAD6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD5DAD6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF397D58), width: 1.5),
        ),
      ),
    );
  }
}
