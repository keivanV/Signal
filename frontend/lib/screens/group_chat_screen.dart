import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/message.dart';
import '../main.dart';

class GroupChatScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final String myUsername;

  const GroupChatScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.myUsername,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Message> messages = [];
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
    ApiService.markGroupRead(widget.groupId);
  }

  void _initSocket() {
    socket = IO.io(ApiService.baseUrl, <String, dynamic>{
      'transports': ['websocket', 'polling'],
      'autoConnect': true,
      'forceNew': true,
    });
    socket.onConnect((_) {
      socket.emit('join', widget.myUsername);
      socket.emit('join_group', widget.groupId);
    });
    socket.connect();

    socket.on('receive_message', (data) {
      final raw = Map<String, dynamic>.from(data as Map);
      final msg = Message.fromJson(raw);
      if (msg.groupId == widget.groupId) _upsert(msg);
    });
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
      final data = await ApiService.getGroupMessages(widget.groupId);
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
    } catch (_) {}
  }

  Future<void> _loadMessages() async {
    try {
      final data = await ApiService.getGroupMessages(widget.groupId);
      setState(() {
        messages = data.map((e) => Message.fromJson(e)).toList();
        loading = false;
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('ریپلای به ${msg.from}'),
        duration: const Duration(milliseconds: 900),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _sendMessage({String? content, String type = 'text'}) async {
    if (content == null || content.trim().isEmpty) return;
    final msgData = {
      'from': widget.myUsername,
      'groupId': widget.groupId,
      'content': content,
      'type': type,
      if (_replyTo != null) 'replyTo': _replyTo!.id,
      if (_replyTo != null) 'replyText': _replyTo!.content ?? '',
      if (_replyTo != null) 'replyFrom': _replyTo!.from,
    };
    socket.emit('send_message', msgData);
    _upsert(Message(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      from: widget.myUsername,
      groupId: widget.groupId,
      content: content,
      type: type,
      replyText: _replyTo?.content,
      replyFrom: _replyTo?.from,
      timestamp: DateTime.now(),
    ));
    _messageController.clear();
    setState(() {
      showEmoji = false;
      _replyTo = null;
    });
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
    return Scaffold(
      backgroundColor: SignalColors.darkBg,
      appBar: AppBar(
        backgroundColor: SignalColors.darkPanel,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Color(0xFF5B8DEF), SignalColors.blue]),
              ),
              child: const Icon(Icons.groups_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Text(widget.groupName, style: const TextStyle(fontWeight: FontWeight.w700)),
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
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.from == widget.myUsername;
                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: GestureDetector(
                          onLongPress: () => _startReply(msg),
                          onHorizontalDragEnd: (d) {
                            if ((d.primaryVelocity ?? 0).abs() > 180) _startReply(msg);
                          },
                          child: Container(
                          constraints: const BoxConstraints(maxWidth: 280),
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                          decoration: BoxDecoration(
                            color: isMe ? SignalColors.bubbleMine : SignalColors.bubbleOther,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(isMe ? 16 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 16),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(msg.from, style: const TextStyle(fontSize: 12, color: SignalColors.blue, fontWeight: FontWeight.w700)),
                              if (msg.replyText != null && msg.replyText!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.black26,
                                    borderRadius: BorderRadius.circular(8),
                                    border: const Border(right: BorderSide(color: SignalColors.blue, width: 3)),
                                  ),
                                  child: Text(
                                    '${msg.replyFrom ?? ''}: ${msg.replyText}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Color(0xFFB7C6D4), fontSize: 12),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(msg.content ?? '', style: const TextStyle(color: Colors.white, fontSize: 15.5)),
                              const SizedBox(height: 3),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  DateFormat('HH:mm').format(msg.timestamp),
                                  style: const TextStyle(fontSize: 11, color: Color(0xFFB7C6D4)),
                                ),
                              ),
                            ],
                          ),
                        ),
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
                  emojiViewConfig: EmojiViewConfig(backgroundColor: SignalColors.darkPanel),
                  categoryViewConfig: CategoryViewConfig(
                    backgroundColor: SignalColors.darkPanel,
                    indicatorColor: SignalColors.blue,
                    iconColorSelected: SignalColors.blue,
                  ),
                ),
              ),
            ),
          if (_replyTo != null)
            Container(
              color: SignalColors.darkPanel,
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
              child: Row(
                children: [
                  Container(width: 3, height: 36, color: SignalColors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('${_replyTo!.from}: ${_replyTo!.content ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
                  ),
                  IconButton(onPressed: () => setState(() => _replyTo = null), icon: const Icon(Icons.close, color: Colors.white70)),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
            color: SignalColors.darkPanel,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.emoji_emotions_outlined, color: SignalColors.muted),
                  onPressed: () => setState(() => showEmoji = !showEmoji),
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'پیام به گروه',
                      hintStyle: const TextStyle(color: SignalColors.muted),
                      filled: true,
                      fillColor: const Color(0xFF242F3D),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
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
