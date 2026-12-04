import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import '../services/api_service.dart';
import '../main.dart';
import '../widgets/signal_mark.dart';
import '../widgets/signal_toast.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.login(
        _usernameController.text.trim(),
        _passwordController.text,
      );
      await ApiService.saveToken(data['token'], data['username'], data['isAdmin']);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      final raw = e.toString().replaceAll('Exception: ', '');
      final blocked = raw.contains('بسته') || raw.contains('403');
      final title = blocked ? 'حساب بسته شده' : 'ورود ناموفق';
      final body = blocked ? 'ادمین دسترسی این حساب را بسته است.' : 'نام کاربری یا رمز اشتباه است.';
      setState(() => _error = title);
      if (mounted) SignalToast.show(context, title: title, body: body, kind: blocked ? ToastKind.danger : ToastKind.warning);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF07131C), Color(0xFF102433), Color(0xFF0B1A26)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(top: -90, right: -70, child: _Blob(size: 260, color: Color(0x442AABEE))),
            const Positioned(bottom: -80, left: -60, child: _Blob(size: 220, color: Color(0x33229ED9))),
            const Positioned(top: 120, left: -30, child: _Blob(size: 90, color: Color(0x227AD7FF))),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const SignalMark(size: 168)
                        .animate()
                        .fadeIn(duration: 500.ms)
                        .scale(begin: const Offset(0.7, 0.7), duration: 700.ms, curve: Curves.easeOutBack),
                    const SizedBox(height: 8),
                    AnimatedTextKit(
                      animatedTexts: [
                        TypewriterAnimatedText(
                          'سیگنال',
                          textStyle: const TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 1.4,
                          ),
                          speed: const Duration(milliseconds: 110),
                        ),
                      ],
                      totalRepeatCount: 1,
                    ),
                    const SizedBox(height: 6),
                    const Text('پیام‌رسان داخلی', style: TextStyle(color: SignalColors.muted, fontSize: 15))
                        .animate()
                        .fadeIn(delay: 350.ms)
                        .slideY(begin: 0.3),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white.withOpacity(0.08)),
                        boxShadow: [
                          BoxShadow(color: SignalColors.blue.withOpacity(0.12), blurRadius: 30, offset: const Offset(0, 12)),
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildTextField(_usernameController, 'نام کاربری', Icons.person_outline),
                          const SizedBox(height: 12),
                          _buildTextField(_passwordController, 'رمز عبور', Icons.lock_outline, obscure: true),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            StatusCard(
                              title: _error!,
                              body: _error == 'حساب بسته شده'
                                  ? 'ادمین دسترسی این حساب را بسته است.'
                                  : 'نام کاربری یا رمز را دوباره بررسی کن.',
                              kind: _error == 'حساب بسته شده' ? ToastKind.danger : ToastKind.warning,
                            ),
                          ],
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _loading ? null : _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SignalColors.blue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 15),
                                elevation: 10,
                                shadowColor: SignalColors.blue.withOpacity(0.55),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                                    )
                                  : const Text('ورود', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.18),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, IconData icon, {bool obscure = false}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: SignalColors.muted),
        prefixIcon: Icon(icon, color: SignalColors.blue),
        filled: true,
        fillColor: const Color(0xFF0E1C28),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  const _Blob({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.18, 1.18), duration: 2600.ms)
        .fade(begin: 0.35, end: 1, duration: 2600.ms);
  }
}
