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
    socket.emit('join_group', widget.groupId);

    socket.on('receive_message', (data) {
      final msg = Message.fromJson(data);
      if (msg.groupId == widget.groupId) {
        setState(() => messages.add(msg));
        _scrollToBottom();
      }
    });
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

  Future<void> _sendMessage({String? content, String type = 'text'}) async {
    if (content == null || content.trim().isEmpty) return;
    final msgData = {
      'from': widget.myUsername,
      'groupId': widget.groupId,
      'content': content,
      'type': type,
    };
    socket.emit('send_message', msgData);
    _messageController.clear();
    setState(() => showEmoji = false);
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
                        ).animate().fadeIn(duration: 180.ms),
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
