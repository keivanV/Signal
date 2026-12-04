import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import '../services/api_service.dart';
import '../main.dart';
import '../widgets/signal_mark.dart';
import '../widgets/signal_toast.dart';
import '../widgets/raid_fx.dart';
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
      backgroundColor: const Color(0xFF050505),
      body: RaidBackdrop(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('> RAID // SIGNAL NODE', style: TextStyle(color: SignalColors.blue, letterSpacing: 3, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                const GlitchText('سیگنال'),
                const SizedBox(height: 6),
                const Text('internal messenger  ·  encrypted channel', style: TextStyle(color: SignalColors.muted, fontSize: 13)),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xCC050505),
                    border: Border.all(color: SignalColors.blue.withOpacity(0.7)),
                    boxShadow: [BoxShadow(color: SignalColors.blue.withOpacity(0.25), blurRadius: 24)],
                  ),
                  child: Column(
                    children: [
                      _buildTextField(_usernameController, 'username', Icons.terminal),
                      const SizedBox(height: 12),
                      _buildTextField(_passwordController, 'password', Icons.lock_outline, obscure: true),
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
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            elevation: 12,
                            shadowColor: SignalColors.blue.withOpacity(0.7),
                            shape: const RoundedRectangleBorder(),
                          ),
                          child: _loading
                              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                              : const Text('ENTER NODE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.4)),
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

  Widget _buildTextField(TextEditingController controller, String hint, IconData icon, {bool obscure = false}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: SignalColors.blue, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: SignalColors.muted),
        prefixIcon: Icon(icon, color: SignalColors.blue),
        filled: true,
        fillColor: const Color(0xFF080808),
        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: SignalColors.blue.withOpacity(0.35))),
        focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: SignalColors.blue, width: 1.4)),
      ),
    );
  }
}
