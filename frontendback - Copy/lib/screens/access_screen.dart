import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api_service.dart';
import '../widgets/signal_toast.dart';

class AccessScreen extends StatefulWidget {
  const AccessScreen({super.key});

  @override
  State<AccessScreen> createState() => _AccessScreenState();
}

class _AccessScreenState extends State<AccessScreen> {
  List<dynamic> users = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      users = await ApiService.getAdminUsers();
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  Future<void> _set(String username, Map<String, dynamic> patch) async {
    try {
      await ApiService.setAccess(username, patch);
      if (!mounted) return;
      SignalToast.show(context, title: 'ذخیره شد', body: 'دسترسی کاربر به‌روز شد', kind: ToastKind.success);
      await _load();
    } catch (e) {
      if (!mounted) return;
      SignalToast.show(context, title: 'خطا', body: e.toString().replaceAll('Exception: ', ''), kind: ToastKind.danger);
    }
  }

  Future<void> _resetPassword(String username) async {
    final controller = TextEditingController();
    final pass = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF17212B),
        title: Text('رمز جدید برای $username', style: const TextStyle(color: Colors.white)),
        content: TextField(controller: controller, style: const TextStyle(color: Colors.white), obscureText: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('ثبت')),
        ],
      ),
    );
    if (pass == null || pass.length < 8) return;
    await _set(username, {'password': pass});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SignalColors.darkBg,
      appBar: AppBar(
        backgroundColor: SignalColors.darkPanel,
        title: const Text('مدیریت دسترسی', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: SignalColors.blue))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: users.length,
              itemBuilder: (context, i) {
                final u = users[i];
                final name = (u['username'] ?? '').toString();
                final active = u['active'] != false;
                final canMessage = u['canMessage'] != false;
                final canFile = u['canFile'] != false;
                final canGroup = u['canGroup'] != false;
                return Card(
                  color: Colors.white.withOpacity(0.05),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('حساب فعال', style: TextStyle(color: Colors.white)),
                          value: active,
                          onChanged: (v) => _set(name, {'active': v}),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('ارسال پیام', style: TextStyle(color: Colors.white)),
                          value: canMessage,
                          onChanged: (v) => _set(name, {'canMessage': v}),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('ارسال فایل', style: TextStyle(color: Colors.white)),
                          value: canFile,
                          onChanged: (v) => _set(name, {'canFile': v}),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('ساخت گروه', style: TextStyle(color: Colors.white)),
                          value: canGroup,
                          onChanged: (v) => _set(name, {'canGroup': v}),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => _resetPassword(name),
                            icon: const Icon(Icons.key_rounded),
                            label: const Text('تغییر رمز'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
