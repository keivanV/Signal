import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'dart:io';
import '../services/api_service.dart';
import '../models/message.dart';
import '../main.dart';
import '../widgets/police_bot.dart';
import '../widgets/download_fx.dart';
import '../widgets/name_badge.dart';
import '../widgets/signal_toast.dart';
import '../widgets/chat_hue.dart';
import '../widgets/raid_fx.dart';

class ChatScreen extends StatefulWidget {
  final String otherUsername;
  final String myUsername;
  final bool blueTick;
  final String tag;

  const ChatScreen({
    super.key,
    required this.otherUsername,
    required this.myUsername,
    this.blueTick = false,
    this.tag = '',
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Message> messages = [];
  final Set<String> _seen = {};
  Message? _replyTo;
  late IO.Socket socket;
  Timer? _poll;
  bool showEmoji = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _initSocket();
    _loadMessages();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
    ApiService.markRead(widget.otherUsername);
  }

  void _initSocket() {
    socket = IO.io(ApiService.baseUrl, <String, dynamic>{
      'transports': ['websocket', 'polling'],
      'autoConnect': true,
      'forceNew': true,
    });
    socket.onConnect((_) {
      socket.emit('join', widget.myUsername);
    });
    socket.connect();

    socket.on('messages_read', (data) {
      final by = data['by']?.toString();
      if (by == null || by != widget.otherUsername) return;
      setState(() {
        messages = messages
            .map((m) => m.from == widget.myUsername && !m.readBy.contains(by)
                ? Message(
                    id: m.id,
                    from: m.from,
                    to: m.to,
                    groupId: m.groupId,
                    content: m.content,
                    type: m.type,
                    fileName: m.fileName,
                    fileUrl: m.fileUrl,
                    replyTo: m.replyTo,
                    replyText: m.replyText,
                    replyFrom: m.replyFrom,
                    ticketUser: m.ticketUser,
                    readBy: [...m.readBy, by],
                    timestamp: m.timestamp,
                  )
                : m)
            .toList();
      });
    });

    socket.on('receive_message', (data) {
      final raw = Map<String, dynamic>.from(data as Map);
      final msg = Message.fromJson(raw);
      if (_belongsHere(msg)) {
        _upsert(msg);
        if (msg.from != widget.myUsername) ApiService.markRead(widget.otherUsername);
      }
    });
  }

  bool _belongsHere(Message msg) {
    const bot = 'adminBot';
    const admin = 'keyvan09120212280';
    if (widget.otherUsername == bot) {
      if (widget.myUsername == admin) {
        return msg.to == bot || msg.from == bot || (msg.ticketUser?.isNotEmpty ?? false);
      }
      return (msg.from == widget.myUsername && msg.to == bot) || (msg.from == bot && msg.to == widget.myUsername);
    }
    return (msg.from == widget.myUsername && msg.to == widget.otherUsername) ||
        (msg.from == widget.otherUsername && msg.to == widget.myUsername);
  }

  void _upsert(Message msg) {
    final index = messages.indexWhere((m) => m.id.isNotEmpty && m.id == msg.id);
    setState(() {
      if (index >= 0) {
        messages[index] = msg;
      } else {
        messages.removeWhere((m) =>
            m.id.startsWith('local-') && m.from == msg.from && m.content == msg.content);
        messages.add(msg);
      }
    });
    _scrollToBottom();
  }

  Future<void> _refresh() async {
    try {
      final data = await ApiService.getMessages(widget.otherUsername);
      if (!mounted) return;
      final incoming = data.map((e) => Message.fromJson(Map<String, dynamic>.from(e))).toList();
      setState(() {
        final locals = messages.where((m) => m.id.startsWith('local-')).toList();
        messages = incoming;
        for (final local in locals) {
          final echoed = incoming.any((m) => m.from == local.from && m.content == local.content);
          if (!echoed) messages.add(local);
        }
        loading = false;
      });
      ApiService.markRead(widget.otherUsername);
    } catch (_) {}
  }

  Future<void> _loadMessages() async {
    try {
      final data = await ApiService.getMessages(widget.otherUsername);
      setState(() {
        messages = data.map((e) => Message.fromJson(e)).toList();
        loading = false;
        for (final m in messages) {
          _seen.add(m.id.isEmpty ? m.timestamp.toIso8601String() : m.id);
        }
      });
      _scrollToBottom();
    } catch (e) {
      setState(() => loading = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _startReply(Message msg) {
    setState(() => _replyTo = msg);
    SignalToast.show(context, title: 'ریپلای', body: 'جواب به ${msg.ticketUser ?? msg.from}', kind: ToastKind.info);
  }

  Future<void> _sendMessage({String? content, String type = 'text'}) async {
    if (content == null || content.trim().isEmpty) return;
    final msgData = {
      'from': widget.myUsername,
      'to': widget.otherUsername,
      'content': content,
      'type': type,
      if (_replyTo != null) 'replyTo': _replyTo!.id,
      if (_replyTo != null) 'replyText': _replyTo!.content ?? _replyTo!.fileName ?? '',
      if (_replyTo != null) 'replyFrom': _replyTo!.ticketUser ?? _replyTo!.from,
    };
    socket.emit('send_message', msgData);
    _upsert(Message(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      from: widget.myUsername,
      to: widget.otherUsername,
      content: content,
      type: type,
      replyText: _replyTo?.content ?? _replyTo?.fileName,
      replyFrom: _replyTo?.ticketUser ?? _replyTo?.from,
      timestamp: DateTime.now(),
    ));
    _messageController.clear();
    setState(() {
      showEmoji = false;
      _replyTo = null;
    });
  }

  Future<void> _showTransfer({
    required String name,
    required String mode,
    required Future<void> Function(void Function(double, double) onProgress) work,
  }) async {
    final progress = ValueNotifier<double>(0);
    final speed = ValueNotifier<double>(0);
    final done = ValueNotifier<bool>(false);
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      pageBuilder: (_, __, ___) => TransferFx(
        name: name,
        mode: mode,
        progress: progress,
        speed: speed,
        done: done,
      ),
    );
    try {
      await work((p, s) {
        progress.value = p;
        speed.value = s;
      });
      progress.value = 1;
      done.value = true;
      await Future.delayed(const Duration(milliseconds: 1200));
    } finally {
      if (mounted) Navigator.of(context, rootNavigator: true).maybePop();
      progress.dispose();
      speed.dispose();
      done.dispose();
    }
  }

  Future<void> _downloadFile(Message msg) async {
    final url = msg.fileUrl;
    if (url == null || url.isEmpty) {
      if (mounted) SignalToast.show(context, title: 'فایل نیست', body: 'لینک این فایل موجود نیست', kind: ToastKind.warning);
      return;
    }
    final name = msg.fileName ?? url.split('/').last;
    List<int>? bytes;
    try {
      await _showTransfer(
        name: name,
        mode: 'download',
        work: (onProgress) async {
          bytes = await ApiService.fastDownload(url, fileName: name, onProgress: onProgress);
        },
      );
      if (bytes == null) return;
      final savePath = await FilePicker.platform.saveFile(dialogTitle: 'ذخیره فایل', fileName: name);
      if (savePath == null) return;
      await File(savePath).writeAsBytes(bytes!);
    } catch (e) {
      if (mounted) SignalToast.show(context, title: 'دانلود ناموفق', body: '$e', kind: ToastKind.danger);
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.single.path == null) return;
    final filePath = result.files.single.path!;
    final fileName = result.files.single.name;
    try {
      await _showTransfer(
        name: fileName,
        mode: 'upload',
        work: (onProgress) => ApiService.uploadFile(widget.otherUsername, filePath, fileName, onProgress: onProgress),
      );
      await _loadMessages();
    } catch (e) {
      if (mounted) SignalToast.show(context, title: 'ارسال ناموفق', body: '$e', kind: ToastKind.danger);
    }
  }

  @override
  void dispose() {
    socket.disconnect();
    _poll?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? SignalColors.darkBg : SignalColors.lightBg;
    final panel = dark ? SignalColors.darkPanel : Colors.white;
    final mine = dark ? SignalColors.bubbleMine : SignalColors.lightBubbleMine;
    final other = dark ? SignalColors.bubbleOther : SignalColors.lightBubbleOther;
    final text = dark ? Colors.white : SignalColors.lightText;
    final time = dark ? const Color(0xFFB7C6D4) : SignalColors.lightMuted;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: panel,
        foregroundColor: dark ? Colors.white : SignalColors.lightText,
        elevation: dark ? 0 : 0.5,
        titleSpacing: 0,
        actions: const [
          Padding(
            padding: EdgeInsets.only(left: 12),
            child: Center(child: SignalTitle(size: 16)),
          ),
        ],
        title: Row(
          children: [
            widget.otherUsername == 'adminBot'
                ? const PoliceBotAvatar(size: 40)
                : Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ChatHue.of(widget.otherUsername).withOpacity(0.2),
                border: Border.all(color: ChatHue.of(widget.otherUsername)),
              ),
              child: Text(
                      widget.otherUsername.isEmpty ? '?' : widget.otherUsername[0].toUpperCase(),
                      style: TextStyle(color: ChatHue.of(widget.otherUsername), fontWeight: FontWeight.w800),
                    ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                widget.otherUsername == 'adminBot'
                    ? Text('پشتیبانی سیگنال', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: text))
                    : NameBadge(name: widget.otherUsername, blueTick: widget.blueTick, tag: widget.tag, color: text),
                Text(
                  widget.otherUsername == 'adminBot'
                      ? (widget.myUsername == 'keyvan09120212280' ? 'صندوق تیکت‌ها' : 'پشتیبانی')
                      : 'آنلاین',
                  style: const TextStyle(color: SignalColors.blue, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator(color: SignalColors.blue))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.from == widget.myUsername ||
                          (widget.otherUsername == 'adminBot' && widget.myUsername == 'keyvan09120212280' && msg.from == 'adminBot');
                      final who = msg.ticketUser ?? msg.from;
                      final hue = ChatHue.of(widget.otherUsername);
                      final bubble = GestureDetector(
                        onLongPress: () => _startReply(msg),
                        onHorizontalDragEnd: (d) {
                          if ((d.primaryVelocity ?? 0).abs() > 180) _startReply(msg);
                        },
                        child: Container(
                        constraints: const BoxConstraints(maxWidth: 300),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF101418),
                          border: Border(
                            left: BorderSide(color: isMe ? hue : hue.withOpacity(0.45), width: 3),
                            top: BorderSide(color: hue.withOpacity(0.18)),
                            right: BorderSide(color: hue.withOpacity(0.18)),
                            bottom: BorderSide(color: hue.withOpacity(0.18)),
                          ),
                          boxShadow: [
                            BoxShadow(color: hue.withOpacity(0.08), blurRadius: 12),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isMe ? '// you' : '// ${msg.from}',
                              style: TextStyle(color: hue, fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            if (widget.otherUsername == 'adminBot' && widget.myUsername == 'keyvan09120212280')
                              Text(who, style: const TextStyle(color: SignalColors.blue, fontSize: 12, fontWeight: FontWeight.w700)),
                            if (msg.replyText != null && msg.replyText!.isNotEmpty)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: const Border(right: BorderSide(color: SignalColors.blue, width: 3)),
                                ),
                                child: Text(
                                  '${msg.replyFrom ?? ''}: ${msg.replyText}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: text.withOpacity(0.8), fontSize: 12),
                                ),
                              ),
                            if (msg.type == 'broadcast')
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(colors: [Color(0xFFFFC14D), Color(0xFFE07A00)]),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.campaign_rounded, color: Colors.white, size: 14),
                                    SizedBox(width: 4),
                                    Text('پیام رسمی ادمین', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                                  ],
                                ),
                              ),
                            if (msg.type == 'file')
                              InkWell(
                                onTap: () => _downloadFile(msg),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.insert_drive_file_rounded, color: SignalColors.blue, size: 22),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          msg.fileName ?? 'فایل',
                                          style: TextStyle(color: text, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(Icons.download_rounded, color: dark ? Colors.white70 : SignalColors.blue, size: 20),
                                    ],
                                  ),
                                ),
                              )
                            else
                              Text(
                                msg.content ?? '',
                                style: TextStyle(color: text, fontSize: 15, height: 1.4, fontFamily: 'monospace'),
                              ),
                            const SizedBox(height: 3),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  DateFormat('HH:mm').format(msg.timestamp),
                                  style: TextStyle(color: time, fontSize: 11),
                                ),
                                if (isMe) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    msg.readBy.contains(widget.otherUsername) ? Icons.done_all_rounded : Icons.done_rounded,
                                    size: 15,
                                    color: msg.readBy.contains(widget.otherUsername) ? const Color(0xFF53BDEB) : time,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      );
                      final key = msg.id.isEmpty ? '${msg.timestamp.toIso8601String()}-$index' : msg.id;
                      final fresh = _seen.add(key);
                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!isMe)
                              IconButton(
                                tooltip: 'ریپلای',
                                onPressed: () => _startReply(msg),
                                icon: const Icon(Icons.reply_rounded, size: 18, color: SignalColors.muted),
                              ),
                            fresh
                                ? bubble
                                    .animate()
                                    .fadeIn(duration: 220.ms)
                                    .slideY(begin: 0.25, duration: 280.ms, curve: Curves.easeOutCubic)
                                    .scale(begin: const Offset(0.92, 0.92), duration: 280.ms, curve: Curves.easeOutBack)
                                : bubble,
                            if (isMe)
                              IconButton(
                                tooltip: 'ریپلای',
                                onPressed: () => _startReply(msg),
                                icon: const Icon(Icons.reply_rounded, size: 18, color: SignalColors.muted),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          if (showEmoji)
            SizedBox(
              height: 250,
              child: EmojiPicker(
                onEmojiSelected: (category, emoji) {
                  _messageController.text += emoji.emoji;
                },
                config: const Config(
                  emojiViewConfig: EmojiViewConfig(
                    columns: 7,
                    emojiSizeMax: 32.0,
                    backgroundColor: SignalColors.darkPanel,
                  ),
                  categoryViewConfig: CategoryViewConfig(
                    backgroundColor: SignalColors.darkPanel,
                    indicatorColor: SignalColors.blue,
                    iconColor: Colors.white70,
                    iconColorSelected: SignalColors.blue,
                  ),
                  bottomActionBarConfig: BottomActionBarConfig(
                    backgroundColor: SignalColors.darkPanel,
                    buttonColor: Colors.transparent,
                    buttonIconColor: SignalColors.blue,
                  ),
                ),
              ),
            ),
          if (_replyTo != null)
            Container(
              width: double.infinity,
              color: panel,
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
              child: Row(
                children: [
                  Container(width: 3, height: 36, color: SignalColors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_replyTo!.ticketUser ?? _replyTo!.from, style: const TextStyle(color: SignalColors.blue, fontWeight: FontWeight.w700, fontSize: 12)),
                        Text(_replyTo!.content ?? _replyTo!.fileName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: text, fontSize: 13)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => setState(() => _replyTo = null), icon: Icon(Icons.close, color: dark ? Colors.white70 : SignalColors.lightMuted)),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
            color: panel,
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.emoji_emotions_outlined, color: dark ? SignalColors.muted : SignalColors.lightMuted),
                  onPressed: () => setState(() => showEmoji = !showEmoji),
                ),
                IconButton(
                  icon: Icon(Icons.attach_file, color: dark ? SignalColors.muted : SignalColors.lightMuted),
                  onPressed: _pickFile,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: TextStyle(color: text),
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'پیام',
                      hintStyle: TextStyle(color: dark ? SignalColors.muted : SignalColors.lightMuted),
                      filled: true,
                      fillColor: dark ? const Color(0xFF242F3D) : const Color(0xFFF0F6FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onChanged: (v) {
                      socket.emit('typing', {'from': widget.myUsername, 'to': widget.otherUsername});
                    },
                    onSubmitted: (v) => _sendMessage(content: v),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: SignalColors.blue,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _sendMessage(content: _messageController.text),
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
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
