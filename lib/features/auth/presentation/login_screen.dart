
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widget_previews.dart';

import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;

  static const Color green = Color(0xFF167447);
  static const Color darkGreen = Color(0xFF105B38);
  static const Color ink = Color(0xFF26382E);
  static const Color muted = Color(0xFF849188);

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    await ref.read(authProvider.notifier).login(
      username: _usernameController.text.trim(),
      password: _passwordController.text,
    );
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 14,
        color: Color(0xFFA1AAA3),
      ),
      prefixIcon: Icon(icon, color: green, size: 21),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF7F9F7),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8EDE8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8EDE8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F6F1),
      body: Stack(
        children: [
          // Soft decorative background
          Positioned(
            top: -125,
            right: -90,
            child: _backgroundCircle(290),
          ),
          Positioned(
            bottom: -150,
            left: -110,
            child: _backgroundCircle(320),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 22,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 44,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Company branding
                            Center(
                              child: Image.asset(
                                'assets/images/amruth_logo.png',
                                height: 100,
                                fit: BoxFit.contain,
                              ),
                            ),

                            const SizedBox(height: 12),

                            const Text(
                              'AmruthOps',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 25,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1B5E20),
                                letterSpacing: -0.5,
                              ),
                            ),

                            const SizedBox(height: 5),

                            const Text(
                              'PLANT OPERATIONS MANAGEMENT',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.0,
                                color: Color(0xFF77877B),
                              ),
                            ),

                            const SizedBox(height: 32),

                            // Login card
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                25, 27, 25, 23,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(25),
                                border: Border.all(
                                  color: const Color(0xFFE7EEE7),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF315D3D)
                                        .withValues(alpha: 0.09),
                                    blurRadius: 35,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'Welcome back',
                                      style: TextStyle(
                                        fontSize: 25,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.7,
                                        color: ink,
                                      ),
                                    ),

                                    const SizedBox(height: 7),

                                    const Text(
                                      'Sign in to continue to your workspace.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: muted,
                                        height: 1.5,
                                      ),
                                    ),

                                    const SizedBox(height: 27),

                                    _fieldLabel('USERNAME'),

                                    const SizedBox(height: 9),

                                    TextFormField(
                                      controller: _usernameController,
                                      textInputAction: TextInputAction.next,
                                      decoration: _fieldDecoration(
                                        hint: 'Enter your username',
                                        icon: Icons.person_outline_rounded,
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Please enter your username';
                                        }
                                        return null;
                                      },
                                    ),

                                    const SizedBox(height: 21),

                                    _fieldLabel('PASSWORD'),

                                    const SizedBox(height: 9),

                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _handleLogin(),
                                      decoration: _fieldDecoration(
                                        hint: 'Enter your password',
                                        icon: Icons.lock_outline_rounded,
                                        suffix: IconButton(
                                          onPressed: () {
                                            setState(() {
                                              _obscurePassword =
                                              !_obscurePassword;
                                            });
                                          },
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            color: muted,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please enter your password';
                                        }
                                        return null;
                                      },
                                    ),

                                    if (authState.errorMessage != null) ...[
                                      const SizedBox(height: 17),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF2F0),
                                          borderRadius:
                                          BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.error_outline,
                                              color: Color(0xFFC62828),
                                              size: 19,
                                            ),
                                            const SizedBox(width: 9),
                                            Expanded(
                                              child: Text(
                                                authState.errorMessage!,
                                                style: const TextStyle(
                                                  color: Color(0xFFC62828),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],

                                    const SizedBox(height: 27),

                                    // Sign in button
                                    SizedBox(
                                      height: 55,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                          BorderRadius.circular(15),
                                          gradient: const LinearGradient(
                                            colors: [green, darkGreen],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: green.withValues(
                                                alpha: 0.22,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 5),
                                            ),
                                          ],
                                        ),
                                        child: FilledButton(
                                          onPressed: authState.isLoading
                                              ? null
                                              : _handleLogin,
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                            Colors.transparent,
                                            disabledBackgroundColor:
                                            Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                              BorderRadius.circular(15),
                                            ),
                                          ),
                                          child: authState.isLoading
                                              ? const SizedBox(
                                            height: 22,
                                            width: 22,
                                            child:
                                            CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: Colors.white,
                                            ),
                                          )
                                              : const Row(
                                            mainAxisAlignment:
                                            MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                'Sign In',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight:
                                                  FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              SizedBox(width: 10),
                                              Icon(
                                                Icons.arrow_forward_rounded,
                                                color: Colors.white,
                                                size: 19,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 22),

                                    const Row(
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.verified_user_outlined,
                                          size: 16,
                                          color: green,
                                        ),
                                        SizedBox(width: 7),
                                        Text(
                                          'Secure access to your workspace',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 25),

                            const Text(
                              'AMRUTH GROUPS',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                                color: Color(0xFF91A095),
                              ),
                            ),
                          ],
                        ),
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

  Widget _backgroundCircle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFDDEDE0).withValues(alpha: 0.55),
      ),
    );
  }

  Widget _fieldLabel(String value) {
    return Text(
      value,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: Color(0xFF53665A),
      ),
    );
  }
}

// --------------------------------------------------
// FLUTTER WIDGET PREVIEW
// --------------------------------------------------

@Preview(
  name: 'AmruthOps Login',
  group: 'Authentication',
  size: Size(390, 844),
)
Widget amruthOpsLoginPreview() {
  return ProviderScope(
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF167447),
        ),
      ),
      home: const LoginScreen(),
    ),
  );
}
