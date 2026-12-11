import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_background.dart';
import '../theme/app_colors.dart';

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
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();

  String get fullName =>
      '${firstNameController.text.trim()} ${lastNameController.text.trim()}'
          .trim();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  String? error;
  bool credentialError = false;
  bool loading = false;
  bool signIn = true;
  bool obscurePassword = true;
  bool termsAccepted = false;

  Future<void> submit() async {
    if (!signIn && !termsAccepted) {
      setState(
        () => error = 'Please accept the Terms and Conditions and Privacy Policy to create an account.',
      );
      return;
    }
    if (!signIn && firstNameController.text.trim().isEmpty) {
      setState(() => error = 'Please enter your first name');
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
      credentialError = false;
    });

    try {
      final authResult = signIn
          ? await ApiService.login(
              emailController.text.trim(),
              passwordController.text,
            )
          : await ApiService.register(
              name: fullName,
              email: emailController.text.trim(),
              password: passwordController.text,
            );

      final loginName = authResult.name.trim().isNotEmpty
          ? authResult.name.trim()
          : fullName.isNotEmpty
          ? fullName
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
        final message = exception.toString().replaceFirst('Exception: ', '');
        final lowerMessage = message.toLowerCase();

        setState(() {
          credentialError =
              signIn &&
              (lowerMessage.contains('invalid credentials') ||
                  lowerMessage.contains('incorrect password') ||
                  lowerMessage.contains('wrong password') ||
                  lowerMessage.contains('invalid email or password'));

          error = credentialError ? 'Incorrect email or password.' : message;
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
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const forest = AppColors.primary;
    const background = AppColors.background;
    return Scaffold(
      backgroundColor: background,
      body: AppBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 32,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 16),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SvgPicture.asset(
                              'assets/images/celengance_icon.svg',
                              width: 32,
                              height: 32,
                              fit: BoxFit.contain,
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
                                color: Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x200A280F),
                                    blurRadius: 32,
                                    offset: Offset(0, 18),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // ========================================
                                  // TITLE
                                  // ========================================
                                  Text(
                                    signIn
                                        ? 'Welcome Back'
                                        : 'Create an Account',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111111),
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
                                      fontSize: 13,
                                      color: Color(0xFF9BA29D),
                                      height: 1.35,
                                    ),
                                  ),

                                  const SizedBox(height: 22),

                                  // ========================================
                                  // SIGN IN / SIGN UP SWITCH
                                  // ========================================
                                  Center(
                                    child: Container(
                                      width: 210,
                                      height: 34,
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE7ECE8),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Row(
                                        children: [
                                          _modeButton('Sign In', signIn, () {
                                            if (loading) return;
                                            setState(() {
                                              signIn = true;
                                              error = null;
                                              credentialError = false;
                                            });
                                          }),
                                          _modeButton('Sign Up', !signIn, () {
                                            if (loading) return;
                                            setState(() {
                                              signIn = false;
                                              error = null;
                                              credentialError = false;
                                              termsAccepted = false;
                                            });
                                          }),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 18),

                                  // ========================================
                                  // NAME
                                  // ========================================
                                  if (!signIn) ...[
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _field(
                                            firstNameController,
                                            'First Name',
                                            Icons.person_outline_rounded,
                                            false,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _field(
                                            lastNameController,
                                            'Last Name',
                                            Icons.person_outline_rounded,
                                            false,
                                          ),
                                        ),
                                      ],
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                              const Text(
                                                'I have read and agree to the ',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  height: 1.5,
                                                ),
                                              ),
                                              GestureDetector(
                                                onTap: () =>
                                                    showCelenganceTerms(
                                                      context,
                                                    ),
                                                child: const Text(
                                                  'Terms and Conditions',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    height: 1.5,
                                                    color: forest,
                                                    decoration: TextDecoration
                                                        .underline,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              const Text(
                                                ' and ',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  height: 1.5,
                                                ),
                                              ),
                                              GestureDetector(
                                                onTap: () =>
                                                    showCelenganceTerms(
                                                      context,
                                                    ),
                                                child: const Text(
                                                  'Privacy Policy',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    height: 1.5,
                                                    color: forest,
                                                    decoration: TextDecoration
                                                        .underline,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              const Text(
                                                ' Celengance.',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  height: 1.5,
                                                ),
                                              ),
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
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Text(
                                              signIn
                                                  ? 'Continue'
                                                  : 'Create Account',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                    ),
                                  ),

                                  if (signIn) ...[
                                    const SizedBox(height: 22),

                                    // OR CONTINUE WITH
                                    const Row(
                                      children: [
                                        Expanded(
                                          child: Divider(
                                            color: AppColors.border,
                                            thickness: 1,
                                          ),
                                        ),

                                        Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          child: Text(
                                            'Or Continue With',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),

                                        Expanded(
                                          child: Divider(
                                            color: AppColors.border,
                                            thickness: 1,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 14),

                                    // GOOGLE SIGN IN
                                    Center(
                                      child: SizedBox(
                                        width: 48,
                                        height: 48,
                                        child: OutlinedButton(
                                          onPressed: null,
                                          style: OutlinedButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            backgroundColor: Colors.white,
                                            disabledBackgroundColor:
                                                Colors.white,
                                            side: const BorderSide(
                                              color: AppColors.border,
                                            ),
                                            shape: const CircleBorder(),
                                          ),
                                          child: SvgPicture.asset(
                                            'assets/images/google_logo.svg',
                                            width: 23,
                                            height: 23,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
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
            borderRadius: BorderRadius.circular(14),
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

  Widget _field(
    TextEditingController controller,
    String hint,
    IconData icon,
    bool obscure,
  ) {
    final hasError =
        credentialError &&
        (controller == emailController || controller == passwordController);
    return TextField(
      controller: controller,
      onChanged: (_) {
        if (error != null || credentialError) {
          setState(() {
            error = null;
            credentialError = false;
          });
        }
      },
      obscureText: obscure ? obscurePassword : false,
      keyboardType: hint.startsWith('Email')
          ? TextInputType.emailAddress
          : TextInputType.text,

      cursorColor: AppColors.primary,

      style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),

      decoration: InputDecoration(
        hintText: hint,

        hintStyle: const TextStyle(
          fontSize: 12,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w400,
        ),

        // Leading icon and vertical divider
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 14, right: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 21, color: AppColors.textPrimary),

              const SizedBox(width: 12),

              Container(width: 1, height: 25, color: AppColors.border),
            ],
          ),
        ),

        // Show or hide password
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
                  color: AppColors.textPrimary,
                ),
              )
            : null,

        isDense: true,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.4),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: hasError ? AppColors.error : AppColors.border,
          ),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: hasError ? AppColors.error : AppColors.border,
            width: 1,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: hasError ? AppColors.error : AppColors.emerald,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
