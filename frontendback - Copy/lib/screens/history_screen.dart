import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../main.dart';
import '../services/api_service.dart';
import 'live_watch_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> users = [];
  String query = '';
  bool loading = true;
  int total = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final data = await ApiService.historyOverview();
      users = List<dynamic>.from(data['users'] ?? []);
      total = data['totalMessages'] ?? 0;
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final shown = users.where((u) {
      final name = (u['username'] ?? '').toString().toLowerCase();
      return query.isEmpty || name.contains(query.toLowerCase());
    }).toList();
    return Scaffold(
      backgroundColor: SignalColors.darkBg,
      appBar: AppBar(
        backgroundColor: SignalColors.darkPanel,
        title: const Text('تاریخچه کامل', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: SignalColors.blue))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    onChanged: (v) => setState(() => query = v),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'جستجوی کاربر',
                      hintStyle: const TextStyle(color: SignalColors.muted),
                      prefixIcon: const Icon(Icons.search, color: SignalColors.blue),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.05),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text('$total پیام در کل سیستم', style: const TextStyle(color: SignalColors.muted)),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final u = shown[i];
                      final name = (u['username'] ?? '').toString();
                      return Card(
                        color: Colors.white.withOpacity(0.05),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: ListTile(
                          leading: const Icon(Icons.history_rounded, color: SignalColors.blue),
                          title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            'ارسال ${u['sent'] ?? 0} · دریافت ${u['received'] ?? 0} · فایل ${u['files'] ?? 0}',
                            style: const TextStyle(color: SignalColors.muted),
                          ),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UserHistoryScreen(username: name))),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class UserHistoryScreen extends StatefulWidget {
  final String username;
  const UserHistoryScreen({super.key, required this.username});

  @override
  State<UserHistoryScreen> createState() => _UserHistoryScreenState();
}

class _UserHistoryScreenState extends State<UserHistoryScreen> {
  Map<String, dynamic> data = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      data = await ApiService.userHistory(widget.username);
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final threads = List<dynamic>.from(data['threads'] ?? []);
    final timeline = List<dynamic>.from(data['timeline'] ?? []);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: SignalColors.darkBg,
        appBar: AppBar(
          backgroundColor: SignalColors.darkPanel,
          title: Text(widget.username, style: const TextStyle(fontWeight: FontWeight.w800)),
          bottom: const TabBar(
            indicatorColor: SignalColors.blue,
            tabs: [Tab(text: 'گفتگوها'), Tab(text: 'همه کارها')],
          ),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator(color: SignalColors.blue))
            : TabBarView(
                children: [
                  ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: threads.length,
                    itemBuilder: (context, i) {
                      final t = threads[i];
                      final title = (t['title'] ?? '').toString();
                      return Card(
                        color: Colors.white.withOpacity(0.05),
                        child: ListTile(
                          leading: Icon(t['kind'] == 'group' ? Icons.groups_rounded : Icons.forum_rounded, color: SignalColors.blue),
                          title: Text(title, style: const TextStyle(color: Colors.white)),
                          subtitle: Text('${t['count'] ?? 0} پیام از ابتدا', style: const TextStyle(color: SignalColors.muted)),
                          onTap: t['kind'] == 'dm'
                              ? () {
                                  final users = List<String>.from(t['users'] ?? []);
                                  if (users.length < 2) return;
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => SilentRoomScreen(a: users[0], b: users[1])));
                                }
                              : null,
                        ),
                      );
                    },
                  ),
                  ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: timeline.length,
                    itemBuilder: (context, i) {
                      final m = timeline[i];
                      final when = DateTime.tryParse((m['timestamp'] ?? '').toString());
                      final where = m['groupName'] ?? m['to'] ?? '';
                      return ListTile(
                        dense: true,
                        title: Text('${m['from']} → $where', style: const TextStyle(color: Colors.white, fontSize: 13)),
                        subtitle: Text((m['content'] ?? m['fileName'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: SignalColors.muted)),
                        trailing: Text(when == null ? '' : DateFormat('MM/dd HH:mm').format(when), style: const TextStyle(color: SignalColors.muted, fontSize: 11)),
                      );
                    },
                  ),
                ],
              ),
      ),
    );
  }
}
