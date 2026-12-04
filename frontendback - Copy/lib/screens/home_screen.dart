import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../services/api_service.dart';
import '../services/notify.dart';
import '../main.dart';
import 'chat_screen.dart';
import 'group_chat_screen.dart';
import 'admin_screen.dart';
import 'login_screen.dart';
import 'tickets_screen.dart';
import '../widgets/police_bot.dart';
import '../widgets/name_badge.dart';
import '../widgets/signal_toast.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> users = [];
  List<dynamic> groups = [];
  String? myUsername;
  bool isAdmin = false;
  bool loading = true;
  String _query = '';
  Map<String, int> _chatUnread = {};
  Map<String, int> _groupUnread = {};
  Timer? _badgePoll;
  IO.Socket? _socket;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadUnread();
    _badgePoll = Timer.periodic(const Duration(seconds: 3), (_) => _loadUnread());
    Notify.init();
    _listenInbox();
  }

  void _listenInbox() async {
    final prefs = await SharedPreferences.getInstance();
    final me = prefs.getString('username');
    if (me == null) return;
    _socket = IO.io(ApiService.baseUrl, <String, dynamic>{
      'transports': ['websocket', 'polling'],
      'autoConnect': true,
      'forceNew': true,
    });
    _socket!.onConnect((_) => _socket!.emit('join', me));
    _socket!.connect();
    _socket!.on('receive_message', (data) {
      final from = data['from']?.toString() ?? '';
      final to = data['to']?.toString() ?? '';
      final groupId = data['groupId']?.toString();
      if (from == me) return;
      final text = (data['content'] ?? data['fileName'] ?? 'پیام جدید').toString();
      final ticket = to == 'adminBot' || from == 'adminBot';
      final forMe = to == me || (isAdmin && ticket) || groupId != null;
      if (!forMe && !isAdmin) return;
      _ping(ticket && isAdmin ? 'تیکت جدید' : from, text, group: groupId != null && groupId.isNotEmpty);
      if (groupId != null && groupId.isNotEmpty) {
        setState(() => _groupUnread[groupId] = (_groupUnread[groupId] ?? 0) + 1);
      } else if (isAdmin && to == 'adminBot') {
        setState(() => _chatUnread['adminBot'] = (_chatUnread['adminBot'] ?? 0) + 1);
      } else if (to == me) {
        setState(() => _chatUnread[from] = (_chatUnread[from] ?? 0) + 1);
      }
    });
  }

  void _ping(String from, String text, {bool group = false}) {
    Notify.message(title: group ? 'گروه' : from, body: group ? '$from: $text' : text, id: from.hashCode);
    if (!mounted) return;
    SignalToast.show(context, title: group ? 'پیام گروه' : from, body: text);
  }

  Future<void> _loadUnread() async {
    try {
      final data = await ApiService.unreadCounts();
      final chats = Map<String, dynamic>.from(data['chats'] ?? {});
      final groups = Map<String, dynamic>.from(data['groups'] ?? {});
      if (!mounted) return;
      setState(() {
        _chatUnread = chats.map((k, v) => MapEntry(k, int.tryParse(v.toString()) ?? 0));
        _groupUnread = groups.map((k, v) => MapEntry(k, int.tryParse(v.toString()) ?? 0));
      });
    } catch (_) {}
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    myUsername = prefs.getString('username');
    isAdmin = prefs.getBool('isAdmin') ?? false;
    try {
      users = await ApiService.getAllUsers();
      groups = await ApiService.getMyGroups();
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  List<dynamic> get _people {
    final q = _query.trim().toLowerCase();
    return users.where((u) {
      final name = (u['username'] ?? '').toString();
      if (name == myUsername || name == 'adminBot') return false;
      if (q.isEmpty) return true;
      return name.toLowerCase().contains(q);
    }).toList();
  }

  void _openSupport() {
    if (isAdmin) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const TicketsScreen()));
    } else {
      _openChat('adminBot');
    }
  }

  Widget _pinnedBot() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: Material(
        color: const Color(0xFF16324A),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _openSupport,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                const PoliceBotAvatar(size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('پشتیبانی سیگنال', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 3),
                      Text(
                        isAdmin ? 'صندوق تیکت‌ها — جواب کاربران' : 'ربات پلیس · تیکت بزن',
                        style: const TextStyle(color: Color(0xFFB7D7EA), fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.push_pin_rounded, color: Color(0xFFFFC857), size: 18),
                if ((_chatUnread['adminBot'] ?? 0) > 0) ...[
                  const SizedBox(width: 6),
                  _Badge(count: _chatUnread['adminBot']!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openChat(String username, {bool blueTick = false, String tag = ''}) {
    setState(() => _chatUnread.remove(username));
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          otherUsername: username,
          myUsername: myUsername!,
          blueTick: blueTick,
          tag: tag,
        ),
      ),
    ).then((_) => _loadUnread());
  }

  Future<void> _startNewChat() async {
    final controller = TextEditingController();
    final typed = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF17212B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('چت جدید', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          textInputAction: TextInputAction.done,
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          decoration: InputDecoration(
            hintText: 'یوزرنیم طرف را بنویسید',
            hintStyle: const TextStyle(color: SignalColors.muted),
            filled: true,
            fillColor: const Color(0xFF0E1621),
            prefixIcon: const Icon(Icons.alternate_email, color: SignalColors.blue),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف', style: TextStyle(color: SignalColors.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SignalColors.blue),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('شروع'),
          ),
        ],
      ),
    );

    if (typed == null || typed.isEmpty || !mounted) return;
    if (typed == myUsername) {
      _toast('نمی‌توانی با خودت چت کنی');
      return;
    }

    var exists = users.any((u) => (u['username'] ?? '').toString().toLowerCase() == typed.toLowerCase());
    if (!exists) {
      await _loadData();
      exists = users.any((u) => (u['username'] ?? '').toString().toLowerCase() == typed.toLowerCase());
    }
    if (!mounted) return;
    if (!exists) {
      _toast('کاربری با این یوزرنیم وجود ندارد');
      return;
    }

    final exact = users.firstWhere(
      (u) => (u['username'] ?? '').toString().toLowerCase() == typed.toLowerCase(),
    )['username'] as String;
    _openChat(exact);
  }

  void _toast(String text) {
    final denied = text.contains('اجازه') || text.contains('بسته');
    SignalToast.show(
      context,
      title: denied ? 'دسترسی بسته است' : 'سیگنال',
      body: text.replaceAll('Exception: ', ''),
      kind: denied ? ToastKind.danger : ToastKind.warning,
    );
  }

  void _showCreateGroup() {
    final nameController = TextEditingController();
    final selected = <String>{};
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: const Color(0xFF17212B),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('گروه جدید', style: TextStyle(color: Colors.white)),
          content: SizedBox(
            width: 320,
            height: 360,
            child: Column(
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'نام گروه',
                    labelStyle: const TextStyle(color: SignalColors.muted),
                    filled: true,
                    fillColor: const Color(0xFF0E1621),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text('اعضا', style: TextStyle(color: SignalColors.muted)),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView(
                    children: users.where((u) => u['username'] != myUsername).map((u) {
                      final name = u['username'] as String;
                      return CheckboxListTile(
                        value: selected.contains(name),
                        activeColor: SignalColors.blue,
                        title: Text(name, style: const TextStyle(color: Colors.white)),
                        onChanged: (v) {
                          setLocal(() {
                            if (v == true) {
                              selected.add(name);
                            } else {
                              selected.remove(name);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('لغو', style: TextStyle(color: SignalColors.muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: SignalColors.blue),
              onPressed: () async {
                if (nameController.text.trim().isEmpty || selected.isEmpty) return;
                try {
                  await ApiService.createGroup(nameController.text.trim(), selected.toList());
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadData();
                } catch (e) {
                  _toast(e.toString());
                }
              },
              child: const Text('ساخت'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _badgePoll?.cancel();
    _socket?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDark;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: isDark ? SignalColors.darkBg : SignalColors.lightBg,
        appBar: AppBar(
          backgroundColor: isDark ? SignalColors.darkBar : SignalColors.blue,
          foregroundColor: Colors.white,
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text('سیگنال', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: Colors.white)),
          actions: [
            IconButton(
              tooltip: 'تم',
              icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: Colors.white),
              onPressed: themeProvider.toggleTheme,
            ),
            IconButton(
              tooltip: 'گروه جدید',
              icon: const Icon(Icons.group_add_outlined, color: Colors.white),
              onPressed: _showCreateGroup,
            ),
            if (isAdmin)
              IconButton(
                tooltip: 'ادمین',
                icon: const Icon(Icons.admin_panel_settings_outlined, color: Colors.white),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScreen())),
              ),
            IconButton(
              tooltip: 'خروج',
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () async {
                await ApiService.logout();
                if (mounted) {
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                }
              },
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Color(0xE6FFFFFF),
            labelStyle: TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
            unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w600, color: Color(0xE6FFFFFF)),
            tabs: [
              Tab(text: 'چت‌ها'),
              Tab(text: 'گروه‌ها'),
            ],
          ),
        ),
        body: Stack(
          children: [
            Positioned(
              top: -70,
              right: -40,
              child: _SoftOrb(size: 200, color: isDark ? const Color(0x332AABEE) : const Color(0x552AABEE)),
            ),
            Positioned(
              bottom: 40,
              left: -50,
              child: _SoftOrb(size: 160, color: isDark ? const Color(0x22229ED9) : const Color(0x332AABEE)),
            ),
            loading
                ? const Center(child: CircularProgressIndicator(color: SignalColors.blue))
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                        child: TextField(
                          onChanged: (v) => setState(() => _query = v),
                          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                          decoration: InputDecoration(
                            hintText: 'جستجو در سیگنال',
                            hintStyle: const TextStyle(color: SignalColors.muted),
                            prefixIcon: const Icon(Icons.search, color: SignalColors.blue),
                            filled: true,
                            fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
                            contentPadding: const EdgeInsets.symmetric(vertical: 0),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide(color: SignalColors.blue.withOpacity(0.25)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide(
                                color: isDark ? Colors.white.withOpacity(0.08) : SignalColors.blue.withOpacity(0.18),
                              ),
                            ),
                          ),
                        ),
                      ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.15),
                      Expanded(
                        child: TabBarView(
                          children: [
                            Column(
                              children: [
                                _pinnedBot(),
                                Expanded(
                                  child: _people.isEmpty
                                      ? const _EmptyState(
                                          icon: Icons.forum_outlined,
                                          text: 'چتی نیست\nدکمهٔ پایین را بزن و یوزرنیم را بنویس',
                                        )
                                      : ListView.builder(
                                          padding: const EdgeInsets.only(top: 6, bottom: 100),
                                          itemCount: _people.length,
                                          itemBuilder: (context, index) {
                                            final user = _people[index];
                                            final name = user['username'] as String;
                                            final admin = user['isAdmin'] == true;
                                            final tick = user['blueTick'] == true;
                                            final tag = (user['tag'] ?? '').toString();
                                            return _ChatTile(
                                              title: name,
                                              subtitle: admin ? 'ادمین' : (tag.isNotEmpty ? tag : 'برای شروع چت ضربه بزن'),
                                              letter: name.isEmpty ? '?' : name[0].toUpperCase(),
                                              delay: index,
                                              unread: _chatUnread[name] ?? 0,
                                              blueTick: tick,
                                              tag: tag,
                                              onTap: () => _openChat(name, blueTick: tick, tag: tag),
                                            );
                                          },
                                        ),
                                ),
                              ],
                            ),
                            groups.isEmpty
                                ? const _EmptyState(
                                    icon: Icons.groups_outlined,
                                    text: 'هنوز گروهی نداری',
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.only(top: 6, bottom: 100),
                                    itemCount: groups.length,
                                    itemBuilder: (context, index) {
                                      final group = groups[index];
                                      final name = (group['name'] ?? 'گروه').toString();
                                      final count = (group['members'] as List?)?.length ?? 0;
                                      return _ChatTile(
                                        title: name,
                                        subtitle: '$count عضو',
                                        letter: name.isEmpty ? 'گ' : name[0],
                                        delay: index,
                                        group: true,
                                        unread: _groupUnread[group['_id'].toString()] ?? 0,
                                        onTap: () {
                                          setState(() => _groupUnread.remove(group['_id'].toString()));
                                          ApiService.markGroupRead(group['_id'].toString());
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => GroupChatScreen(
                                                groupId: group['_id'],
                                                groupName: name,
                                                myUsername: myUsername!,
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ],
        ),
        floatingActionButton: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(color: SignalColors.blue.withOpacity(0.55), blurRadius: 22, spreadRadius: 1),
            ],
          ),
          child: FloatingActionButton.extended(
            onPressed: _startNewChat,
            elevation: 0,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('چت جدید', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ).animate()
            .scale(delay: 180.ms, duration: 500.ms, curve: Curves.easeOutBack)
            .fadeIn(duration: 300.ms)
            .then()
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .scale(begin: const Offset(1, 1), end: const Offset(1.05, 1.05), duration: 1400.ms),
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String letter;
  final int delay;
  final int unread;
  final bool group;
  final bool bot;
  final bool blueTick;
  final String tag;
  final VoidCallback onTap;

  const _ChatTile({
    required this.title,
    required this.subtitle,
    required this.letter,
    required this.delay,
    required this.onTap,
    this.unread = 0,
    this.group = false,
    this.bot = false,
    this.blueTick = false,
    this.tag = '',
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Material(
        color: dark ? Colors.white.withOpacity(0.03) : Colors.white,
        elevation: dark ? 0 : 1.5,
        shadowColor: SignalColors.blue.withOpacity(0.18),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: bot
                          ? const [Color(0xFFFFB020), Color(0xFFE85D04)]
                          : group
                              ? const [Color(0xFF5B8DEF), Color(0xFF2AABEE)]
                              : const [Color(0xFF5CC8FF), Color(0xFF1B7FBF)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: SignalColors.blue.withOpacity(0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: bot
                      ? const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 28)
                      : Text(
                          letter,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NameBadge(
                        name: title,
                        blueTick: blueTick,
                        tag: tag,
                        color: dark ? Colors.white : SignalColors.lightText,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: dark ? SignalColors.muted : SignalColors.lightMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (unread > 0) _Badge(count: unread),
              ],
            ),
          ),
        ),
      ),
    ).animate()
        .fadeIn(delay: (45 * delay).ms, duration: 320.ms)
        .slideX(begin: 0.1, delay: (45 * delay).ms, duration: 360.ms)
        .scale(begin: const Offset(0.97, 0.97), delay: (45 * delay).ms, duration: 360.ms);
  }
}

class _Badge extends StatelessWidget {
  final int count;
  const _Badge({required this.count});

  @override
  Widget build(BuildContext context) {
    final text = count > 99 ? '99+' : '$count';
    return Container(
      constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF2AABEE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
    );
  }
}

class _SoftOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _SoftOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    ).animate(onPlay: (c) => c.repeat(reverse: true))
        .scale(begin: const Offset(0.86, 0.86), end: const Offset(1.14, 1.14), duration: 2800.ms)
        .fade(begin: 0.35, end: 1, duration: 2800.ms);
  }
}
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const _EmptyState({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: SignalColors.blue.withOpacity(0.7)),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: SignalColors.muted, height: 1.5),
          ),
        ],
      ),
    ).animate().fadeIn();
  }
}
