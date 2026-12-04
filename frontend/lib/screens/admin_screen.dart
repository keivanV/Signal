import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../main.dart';
import '../services/api_service.dart';
import '../widgets/name_badge.dart';
import 'live_watch_screen.dart';
import 'history_screen.dart';
import 'access_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _broadcastController = TextEditingController();
  bool broadcasting = false;
  List<dynamic> users = [];
  bool loading = true;
  bool creating = false;
  bool obscure = true;

  int get _admins => users.where((u) => u['isAdmin'] == true).length;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => loading = true);
    try {
      users = await ApiService.getAdminUsers();
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _createUser() async {
    final name = _usernameController.text.trim();
    final pass = _passwordController.text;
    if (name.isEmpty || pass.isEmpty) {
      _toast('یوزرنیم و رمز را پر کن');
      return;
    }
    setState(() => creating = true);
    try {
      await ApiService.createUser(name, pass);
      _usernameController.clear();
      _passwordController.clear();
      await _loadUsers();
      _toast('کاربر ساخته شد');
    } catch (e) {
      _toast(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  Future<void> _toggleTick(String username, bool value) async {
    try {
      await ApiService.setBadge(username, blueTick: value);
      _toast(value ? 'تیک آبی داده شد' : 'تیک آبی برداشته شد');
      await _loadUsers();
    } catch (e) {
      _toast(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _editTag(String username, String current) async {
    final controller = TextEditingController(text: current);
    final tag = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF17212B),
        title: const Text('تگ کاربر', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'مثلاً scammer یا VIP', hintStyle: TextStyle(color: SignalColors.muted)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, ''), child: const Text('پاک کردن')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('ثبت')),
        ],
      ),
    );
    if (tag == null) return;
    try {
      await ApiService.setBadge(username, tag: tag);
      _toast(tag.isEmpty ? 'تگ پاک شد' : 'تگ ثبت شد');
      await _loadUsers();
    } catch (e) {
      _toast(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _broadcast() async {
    final text = _broadcastController.text.trim();
    if (text.isEmpty) {
      _toast('متن پیام همگانی را بنویس');
      return;
    }
    setState(() => broadcasting = true);
    try {
      final sent = await ApiService.broadcast(text);
      _broadcastController.clear();
      _toast('برای $sent کاربر ارسال شد');
    } catch (e) {
      _toast(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => broadcasting = false);
    }
  }

  Future<void> _export() async {
    try {
      final data = await ApiService.exportAll();
      final jsonStr = const JsonEncoder.withIndent('  ').convert(data);
      await Clipboard.setData(ClipboardData(text: jsonStr));
      _toast('خروجی JSON در کلیپ‌بورد کپی شد');
    } catch (e) {
      _toast(e.toString().replaceAll('Exception: ', ''));
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF243447),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SignalColors.darkBg,
      body: Stack(
        children: [
          const _GlowOrb(top: -90, right: -70, size: 240, color: Color(0x552AABEE)),
          const _GlowOrb(bottom: -60, left: -50, size: 200, color: Color(0x33229ED9)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
                      ),
                      const Expanded(
                        child: Text(
                          'داشبورد ادمین',
                          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                      ),
                      _IconAction(icon: Icons.refresh, onTap: _loadUsers),
                      const SizedBox(width: 8),
                      _IconAction(icon: Icons.download_rounded, onTap: _export),
                    ],
                  ),
                ).animate().fadeIn(duration: 300.ms),
                Expanded(
                  child: loading
                      ? const Center(child: CircularProgressIndicator(color: SignalColors.blue))
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          children: [
                            const Text(
                              'سیگنال · کنترل کامل کاربران و تاریخچه',
                              style: TextStyle(color: SignalColors.muted),
                            ).animate().fadeIn(delay: 80.ms),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: _StatCard(
                                    label: 'کاربران',
                                    value: '${users.length}',
                                    icon: Icons.people_alt_rounded,
                                    delay: 100,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _StatCard(
                                    label: 'ادمین',
                                    value: '$_admins',
                                    icon: Icons.shield_rounded,
                                    delay: 180,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _StatCard(
                                    label: 'عادی',
                                    value: '${users.length - _admins}',
                                    icon: Icons.person_rounded,
                                    delay: 260,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            _Glass(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.visibility_rounded, color: SignalColors.blue),
                                      SizedBox(width: 8),
                                      Text('دیده‌بان زنده', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'ببین الان کی با کی چت می‌کند و وارد اتاقشان شو. سین ثبت نمی‌شود.',
                                    style: TextStyle(color: SignalColors.muted, fontSize: 12),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveWatchScreen())),
                                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1B6FD6)),
                                      icon: const Icon(Icons.sensors_rounded),
                                      label: const Text('ورود به دیده‌بان'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _Glass(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.history_rounded, color: SignalColors.blue),
                                      SizedBox(width: 8),
                                      Text('تاریخچه کامل', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'از اول تا آخر: هر چت، فایل، گروه و کاری که هر کاربر کرده.',
                                    style: TextStyle(color: SignalColors.muted, fontSize: 12),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
                                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1B6FD6)),
                                      icon: const Icon(Icons.manage_search_rounded),
                                      label: const Text('بررسی تاریخچه'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _Glass(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.admin_panel_settings_rounded, color: SignalColors.blue),
                                      SizedBox(width: 8),
                                      Text('مدیریت دسترسی', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'حساب را ببند، پیام و فایل و گروه را محدود کن، یا رمز را عوض کن.',
                                    style: TextStyle(color: SignalColors.muted, fontSize: 12),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccessScreen())),
                                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1B6FD6)),
                                      icon: const Icon(Icons.tune_rounded),
                                      label: const Text('تنظیم دسترسی‌ها'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _Glass(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.campaign_rounded, color: SignalColors.blue),
                                      SizedBox(width: 8),
                                      Text('ارسال همگانی', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'این پیام با قالب رسمی ادمین برای همه می‌رود و از طرف خود ادمین دیده می‌شود.',
                                    style: TextStyle(color: SignalColors.muted, fontSize: 12),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _broadcastController,
                                    minLines: 2,
                                    maxLines: 4,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: InputDecoration(
                                      hintText: 'متن پیام همگانی...',
                                      hintStyle: const TextStyle(color: SignalColors.muted),
                                      filled: true,
                                      fillColor: const Color(0xFF0E1621),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: broadcasting ? null : _broadcast,
                                      style: FilledButton.styleFrom(backgroundColor: SignalColors.blue),
                                      icon: broadcasting
                                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                          : const Icon(Icons.send_rounded),
                                      label: Text(broadcasting ? 'در حال ارسال...' : 'ارسال به همه'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _Glass(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.person_add_alt_1_rounded, color: SignalColors.blue),
                                      SizedBox(width: 8),
                                      Text(
                                        'ساخت کاربر جدید',
                                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  _Field(
                                    controller: _usernameController,
                                    hint: 'یوزرنیم یکتا',
                                    icon: Icons.alternate_email,
                                  ),
                                  const SizedBox(height: 10),
                                  _Field(
                                    controller: _passwordController,
                                    hint: 'رمز عبور',
                                    icon: Icons.lock_outline,
                                    obscure: obscure,
                                    suffix: IconButton(
                                      onPressed: () => setState(() => obscure = !obscure),
                                      icon: Icon(
                                        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                        color: SignalColors.muted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton.icon(
                                      onPressed: creating ? null : _createUser,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: SignalColors.blue,
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      ),
                                      icon: creating
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                            )
                                          : const Icon(Icons.add_rounded),
                                      label: Text(creating ? 'در حال ساخت...' : 'ساخت کاربر'),
                                    ),
                                  ),
                                ],
                              ),
                            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.08),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'کاربران',
                                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _export,
                                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                                  label: const Text('خروجی JSON'),
                                  style: TextButton.styleFrom(foregroundColor: SignalColors.blue),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (users.isEmpty)
                              const _Glass(
                                child: Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(18),
                                    child: Text('کاربری نیست', style: TextStyle(color: SignalColors.muted)),
                                  ),
                                ),
                              )
                            else
                              ...List.generate(users.length, (i) {
                                final u = users[i];
                                final name = (u['username'] ?? '').toString();
                                final admin = u['isAdmin'] == true;
                                final tick = u['blueTick'] == true;
                                final tag = (u['tag'] ?? '').toString();
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _Glass(
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              colors: admin
                                                  ? const [Color(0xFFFFB020), Color(0xFFE07A00)]
                                                  : const [SignalColors.blue, SignalColors.blueDeep],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: (admin ? const Color(0xFFFFB020) : SignalColors.blue)
                                                    .withOpacity(0.35),
                                                blurRadius: 12,
                                              ),
                                            ],
                                          ),
                                          child: Text(
                                            name.isEmpty ? '?' : name[0].toUpperCase(),
                                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              NameBadge(name: name, blueTick: tick, tag: tag, size: 15.5),
                                              const SizedBox(height: 3),
                                              Text(
                                                admin ? 'دسترسی کامل به همهٔ چت‌ها' : 'کاربر عادی',
                                                style: const TextStyle(color: SignalColors.muted, fontSize: 12.5),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: admin
                                                ? const Color(0x33FFB020)
                                                : SignalColors.blue.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            admin ? 'ادمین' : 'کاربر',
                                            style: TextStyle(
                                              color: admin ? const Color(0xFFFFC14D) : SignalColors.blue,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: tick ? 'گرفتن تیک آبی' : 'دادن تیک آبی',
                                          onPressed: () => _toggleTick(name, !tick),
                                          icon: Icon(Icons.verified_rounded, color: tick ? const Color(0xFF53BDEB) : SignalColors.muted),
                                        ),
                                        IconButton(
                                          tooltip: 'تگ',
                                          onPressed: () => _editTag(name, tag),
                                          icon: const Icon(Icons.sell_outlined, color: SignalColors.blue),
                                        ),
                                      ],
                                    ),
                                  ).animate()
                                      .fadeIn(delay: (50 * i).ms, duration: 320.ms)
                                      .slideX(begin: 0.08, delay: (50 * i).ms, duration: 360.ms)
                                      .scale(begin: const Offset(0.96, 0.96), delay: (50 * i).ms, duration: 360.ms),
                                );
                              }),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final int delay;
  const _StatCard({required this.label, required this.value, required this.icon, required this.delay});

  @override
  Widget build(BuildContext context) {
    return _Glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: SignalColors.blue, size: 20),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: SignalColors.muted, fontSize: 12)),
        ],
      ),
    ).animate()
        .fadeIn(delay: delay.ms, duration: 400.ms)
        .scale(begin: const Offset(0.86, 0.86), delay: delay.ms, duration: 450.ms, curve: Curves.easeOutBack)
        .slideY(begin: 0.12, delay: delay.ms, duration: 400.ms);
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final Widget? suffix;
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: SignalColors.muted),
        prefixIcon: Icon(icon, color: SignalColors.blue),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFF0E1621),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  final Widget child;
  const _Glass({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: child,
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconAction({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withOpacity(0.06),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double? top;
  final double? right;
  final double? bottom;
  final double? left;
  final double size;
  final Color color;
  const _GlowOrb({this.top, this.right, this.bottom, this.left, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      right: right,
      bottom: bottom,
      left: left,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    ).animate(onPlay: (c) => c.repeat(reverse: true))
        .scale(begin: const Offset(0.88, 0.88), end: const Offset(1.12, 1.12), duration: 2600.ms)
        .fade(begin: 0.4, end: 1, duration: 2600.ms);
  }
}
