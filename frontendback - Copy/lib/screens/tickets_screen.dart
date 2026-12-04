import 'dart:async';
import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api_service.dart';
import '../widgets/police_bot.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  List<dynamic> tickets = [];
  bool loading = true;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    ApiService.markRead('adminBot');
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _load(silent: true));
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => loading = true);
    try {
      tickets = await ApiService.getTickets();
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SignalColors.darkBg,
      appBar: AppBar(
        backgroundColor: SignalColors.darkPanel,
        title: const Row(
          children: [
            PoliceBotAvatar(size: 34),
            SizedBox(width: 10),
            Text('تیکت‌های پشتیبانی', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: SignalColors.blue))
          : tickets.isEmpty
              ? const Center(child: Text('هنوز تیکتی نیست', style: TextStyle(color: SignalColors.muted)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: tickets.length,
                  itemBuilder: (context, i) {
                    final t = tickets[i];
                    final user = (t['username'] ?? '').toString();
                    final last = (t['last']?['content'] ?? '').toString();
                    return Card(
                      color: Colors.white.withOpacity(0.05),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: SignalColors.blue,
                          child: Text(user.isEmpty ? '?' : user[0].toUpperCase(), style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text(user, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        subtitle: Text(last, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: SignalColors.muted)),
                        trailing: const Icon(Icons.chevron_left, color: SignalColors.blue),
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => TicketChatScreen(username: user)));
                          _load(silent: true);
                        },
                      ),
                    );
                  },
                ),
    );
  }
}

class TicketChatScreen extends StatefulWidget {
  final String username;
  const TicketChatScreen({super.key, required this.username});

  @override
  State<TicketChatScreen> createState() => _TicketChatScreenState();
}

class _TicketChatScreenState extends State<TicketChatScreen> {
  final _controller = TextEditingController();
  List<dynamic> messages = [];
  bool sending = false;
  Timer? _poll;
  Map? _replyTo;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _load());
  }

  Future<void> _load() async {
    try {
      final all = await ApiService.getTickets();
      final mine = all.cast<Map>().where((t) => t['username'] == widget.username);
      if (mine.isEmpty || !mounted) return;
      setState(() => messages = List<dynamic>.from(mine.first['messages'] ?? []));
    } catch (_) {}
  }

  Future<void> _reply() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => sending = true);
    try {
      await ApiService.replyTicket(
        widget.username,
        text,
        replyTo: _replyTo?['_id']?.toString(),
        replyText: (_replyTo?['content'] ?? '').toString(),
        replyFrom: (_replyTo?['from'] ?? widget.username).toString(),
      );
      _controller.clear();
      setState(() => _replyTo = null);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SignalColors.darkBg,
      appBar: AppBar(
        backgroundColor: SignalColors.darkPanel,
        title: Text('تیکت ${widget.username}', style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, i) {
                final m = messages[i];
                final fromBot = m['from'] == 'adminBot';
                return Align(
                  alignment: fromBot ? Alignment.centerRight : Alignment.centerLeft,
                  child: GestureDetector(
                    onLongPress: () => setState(() => _replyTo = Map<String, dynamic>.from(m as Map)),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 280),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: fromBot ? SignalColors.bubbleMine : SignalColors.bubbleOther,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(fromBot ? 'پاسخ شما' : widget.username, style: const TextStyle(color: SignalColors.blue, fontSize: 12, fontWeight: FontWeight.w700)),
                          if ((m['replyText'] ?? '').toString().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('${m['replyFrom'] ?? ''}: ${m['replyText']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFB7C6D4), fontSize: 12)),
                          ],
                          const SizedBox(height: 3),
                          Text((m['content'] ?? '').toString(), style: const TextStyle(color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            color: SignalColors.darkPanel,
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
            child: Column(
              children: [
                if (_replyTo != null)
                  Row(
                    children: [
                      Container(width: 3, height: 32, color: SignalColors.blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'ریپلای: ${_replyTo!['content'] ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                      IconButton(onPressed: () => setState(() => _replyTo = null), icon: const Icon(Icons.close, color: Colors.white70)),
                    ],
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'جواب تیکت...',
                          hintStyle: const TextStyle(color: SignalColors.muted),
                          filled: true,
                          fillColor: const Color(0xFF242F3D),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                        ),
                        onSubmitted: (_) => _reply(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: sending ? null : _reply,
                      icon: const Icon(Icons.send_rounded, color: SignalColors.blue),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
