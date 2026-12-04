import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../main.dart';
import '../models/message.dart';
import '../services/api_service.dart';
import '../widgets/download_fx.dart';
import '../widgets/signal_toast.dart';

class LiveWatchScreen extends StatefulWidget {
  const LiveWatchScreen({super.key});

  @override
  State<LiveWatchScreen> createState() => _LiveWatchScreenState();
}

class _LiveWatchScreenState extends State<LiveWatchScreen> {
  List<dynamic> pairs = [];
  final Map<String, String> typing = {};
  late IO.Socket socket;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _load());
    socket = IO.io(ApiService.baseUrl, <String, dynamic>{
      'transports': ['websocket', 'polling'],
      'autoConnect': true,
      'forceNew': true,
    });
    socket.onConnect((_) => socket.emit('join_watch', 'keyvan09120212280'));
    socket.connect();
    socket.on('watch_message', (_) => _load());
    socket.on('watch_typing', (data) {
      final from = data['from']?.toString() ?? '';
      final to = data['to']?.toString() ?? '';
      if (from.isEmpty || to.isEmpty) return;
      final key = ([from, to]..sort()).join('|');
      setState(() => typing[key] = from);
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && typing[key] == from) setState(() => typing.remove(key));
      });
    });
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.livePairs();
      if (mounted) setState(() => pairs = data);
    } catch (_) {}
  }

  @override
  void dispose() {
    _poll?.cancel();
    socket.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SignalColors.darkBg,
      appBar: AppBar(
        backgroundColor: SignalColors.darkPanel,
        title: const Text('دیده‌بان زنده', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: pairs.isEmpty
          ? const Center(child: Text('فعلاً گفتگوی فعالی نیست', style: TextStyle(color: SignalColors.muted)))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: pairs.length,
              itemBuilder: (context, i) {
                final p = pairs[i];
                final users = List<String>.from(p['users'] ?? []);
                final key = users.join('|');
                final who = typing[key];
                return Card(
                  color: Colors.white.withOpacity(0.05),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: const Icon(Icons.visibility_rounded, color: SignalColors.blue),
                    title: Text(users.join('  ↔  '), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      who != null ? '$who در حال نوشتن است...' : (p['last'] ?? '').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: who != null ? const Color(0xFF3DDC97) : SignalColors.muted),
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SilentRoomScreen(a: users[0], b: users[1])),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class SilentRoomScreen extends StatefulWidget {
  final String a;
  final String b;
  const SilentRoomScreen({super.key, required this.a, required this.b});

  @override
  State<SilentRoomScreen> createState() => _SilentRoomScreenState();
}

class _SilentRoomScreenState extends State<SilentRoomScreen> {
  List<Message> messages = [];
  String? typingFrom;
  late IO.Socket socket;
  Timer? _poll;

  bool _inRoom(Message m) {
    return (m.from == widget.a && m.to == widget.b) || (m.from == widget.b && m.to == widget.a);
  }

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _load());
    socket = IO.io(ApiService.baseUrl, <String, dynamic>{
      'transports': ['websocket', 'polling'],
      'autoConnect': true,
      'forceNew': true,
    });
    socket.onConnect((_) => socket.emit('join_watch', 'keyvan09120212280'));
    socket.connect();
    socket.on('watch_message', (data) {
      final msg = Message.fromJson(Map<String, dynamic>.from(data as Map));
      if (!_inRoom(msg)) return;
      setState(() {
        if (!messages.any((m) => m.id == msg.id)) messages.add(msg);
        typingFrom = null;
      });
    });
    socket.on('watch_typing', (data) {
      final from = data['from']?.toString();
      final to = data['to']?.toString();
      if ((from == widget.a && to == widget.b) || (from == widget.b && to == widget.a)) {
        setState(() => typingFrom = from);
      }
    });
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.liveChat(widget.a, widget.b);
      if (!mounted) return;
      setState(() => messages = data.map((e) => Message.fromJson(Map<String, dynamic>.from(e))).toList());
    } catch (_) {}
  }

  @override
  void dispose() {
    _poll?.cancel();
    socket.disconnect();
    super.dispose();
  }

  Future<void> _download(Message msg) async {
    final url = msg.fileUrl;
    if (url == null || url.isEmpty) {
      SignalToast.show(context, title: 'فایل نیست', body: 'لینک این فایل موجود نیست', kind: ToastKind.warning);
      return;
    }
    final name = msg.fileName ?? url.split('/').last;
    final progress = ValueNotifier<double>(0);
    final speed = ValueNotifier<double>(0);
    final done = ValueNotifier<bool>(false);
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      pageBuilder: (_, __, ___) => TransferFx(name: name, mode: 'download', progress: progress, speed: speed, done: done),
    );
    try {
      final bytes = await ApiService.fastDownload(url, fileName: name, onProgress: (p, s) {
        progress.value = p;
        speed.value = s;
      });
      done.value = true;
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) Navigator.of(context, rootNavigator: true).maybePop();
      final savePath = await FilePicker.platform.saveFile(dialogTitle: 'ذخیره فایل نظارتی', fileName: name);
      if (savePath == null) return;
      await File(savePath).writeAsBytes(bytes);
      if (mounted) SignalToast.show(context, title: 'دانلود شد', body: name, kind: ToastKind.success);
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).maybePop();
        SignalToast.show(context, title: 'دانلود ناموفق', body: '$e', kind: ToastKind.danger);
      }
    } finally {
      progress.dispose();
      speed.dispose();
      done.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SignalColors.darkBg,
      appBar: AppBar(
        backgroundColor: SignalColors.darkPanel,
        title: Text('${widget.a}  ↔  ${widget.b}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        actions: const [
          Padding(
            padding: EdgeInsets.only(left: 12),
            child: Icon(Icons.visibility_off_rounded, color: Color(0xFF3DDC97)),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFF16324A),
            padding: const EdgeInsets.all(8),
            child: const Text('حالت خاموش — سین و تیک دوم ثبت نمی‌شود', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB7D7EA), fontSize: 12)),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, i) {
                final m = messages[i];
                final mine = m.from == widget.a;
                return Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 280),
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: mine ? SignalColors.bubbleMine : SignalColors.bubbleOther,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.from, style: const TextStyle(color: SignalColors.blue, fontSize: 12, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        if (m.type == 'file' || (m.fileUrl != null && m.fileUrl!.isNotEmpty))
                          InkWell(
                            onTap: () => _download(m),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black26,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: SignalColors.blue.withOpacity(0.4)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.download_rounded, color: SignalColors.blue, size: 18),
                                  const SizedBox(width: 6),
                                  Flexible(child: Text(m.fileName ?? 'فایل', style: const TextStyle(color: Colors.white))),
                                ],
                              ),
                            ),
                          )
                        else
                          Text(m.content ?? '', style: const TextStyle(color: Colors.white)),
                        const SizedBox(height: 2),
                        Text(DateFormat('HH:mm').format(m.timestamp), style: const TextStyle(color: Color(0xFFB7C6D4), fontSize: 11)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (typingFrom != null)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text('$typingFrom در حال نوشتن است...', style: const TextStyle(color: Color(0xFF3DDC97))),
            ),
        ],
      ),
    );
  }
}
