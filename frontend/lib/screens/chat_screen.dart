import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/message.dart';
import '../main.dart';

class ChatScreen extends StatefulWidget {
  final String otherUsername;
  final String myUsername;

  const ChatScreen({super.key, required this.otherUsername, required this.myUsername});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Message> messages = [];
  final Set<String> _seen = {};
  late IO.Socket socket;
  bool showEmoji = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _initSocket();
    _loadMessages();
  }

  void _initSocket() {
    socket = IO.io(ApiService.baseUrl, <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
    });
    socket.connect();
    socket.emit('join', widget.myUsername);

    socket.on('receive_message', (data) {
      final msg = Message.fromJson(data);
      if ((msg.from == widget.myUsername && msg.to == widget.otherUsername) ||
          (msg.from == widget.otherUsername && msg.to == widget.myUsername)) {
        setState(() => messages.add(msg));
        _scrollToBottom();
      }
    });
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

  Future<void> _sendMessage({String? content, String type = 'text'}) async {
    if (content == null || content.trim().isEmpty) return;
    final msgData = {
      'from': widget.myUsername,
      'to': widget.otherUsername,
      'content': content,
      'type': type,
    };
    socket.emit('send_message', msgData);
    _messageController.clear();
    setState(() => showEmoji = false);
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.single.path != null) {
      final filePath = result.files.single.path!;
      final fileName = result.files.single.name;
      try {
        await ApiService.uploadFile(widget.otherUsername, filePath, fileName);
        // After upload, the backend saves message, but for real-time, emit or reload
        await _loadMessages(); // simple refresh
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فایل ارسال شد')));
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطا: $e')));
      }
    }
  }

  @override
  void dispose() {
    socket.disconnect();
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
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Color(0xFF5CC8FF), SignalColors.blueDeep]),
              ),
              child: Text(
                widget.otherUsername.isEmpty ? '?' : widget.otherUsername[0].toUpperCase(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.otherUsername, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: text)),
                const Text('آنلاین', style: TextStyle(color: SignalColors.blue, fontSize: 12)),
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
                      final isMe = msg.from == widget.myUsername;
                      final key = msg.id.isEmpty ? '${msg.timestamp.toIso8601String()}-$index' : msg.id;
                      final fresh = _seen.add(key);
                      final bubble = Container(
                        constraints: const BoxConstraints(maxWidth: 280),
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                        decoration: BoxDecoration(
                          color: isMe ? mine : other,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(isMe ? 16 : 4),
                            bottomRight: Radius.circular(isMe ? 4 : 16),
                          ),
                          boxShadow: dark
                              ? null
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.06),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (msg.type == 'file')
                              Text('📎 ${msg.fileName ?? "فایل"}', style: TextStyle(color: text))
                            else
                              Text(
                                msg.content ?? '',
                                style: TextStyle(color: text, fontSize: 15.5, height: 1.35),
                              ),
                            const SizedBox(height: 3),
                            Text(
                              DateFormat('HH:mm').format(msg.timestamp),
                              style: TextStyle(color: time, fontSize: 11),
                            ),
                          ],
                        ),
                      );
                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: fresh
                            ? bubble
                                .animate()
                                .fadeIn(duration: 220.ms)
                                .slideY(begin: 0.25, duration: 280.ms, curve: Curves.easeOutCubic)
                                .scale(begin: const Offset(0.92, 0.92), duration: 280.ms, curve: Curves.easeOutBack)
                            : bubble,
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
