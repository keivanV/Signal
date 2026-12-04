class Message {
  final String id;
  final String from;
  final String? to;
  final String? groupId;
  final String? content;
  final String type; // text, emoji, file
  final String? fileName;
  final String? fileUrl;
  final String? replyTo;
  final String? replyText;
  final String? replyFrom;
  final String? ticketUser;
  final List<String> readBy;
  final DateTime timestamp;

  Message({
    required this.id,
    required this.from,
    this.to,
    this.groupId,
    this.content,
    required this.type,
    this.fileName,
    this.fileUrl,
    this.replyTo,
    this.replyText,
    this.replyFrom,
    this.ticketUser,
    this.readBy = const [],
    required this.timestamp,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: _asId(json['_id']),
      from: (json['from'] ?? '').toString(),
      to: json['to']?.toString(),
      groupId: json['groupId'] == null ? null : _asId(json['groupId']),
      content: json['content']?.toString(),
      type: json['type']?.toString() ?? 'text',
      fileName: json['fileName']?.toString(),
      fileUrl: json['fileUrl']?.toString(),
      replyTo: json['replyTo'] == null ? null : _asId(json['replyTo']),
      replyText: json['replyText']?.toString(),
      replyFrom: json['replyFrom']?.toString(),
      ticketUser: json['ticketUser']?.toString(),
      readBy: (json['readBy'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  static String _asId(dynamic value) {
    if (value == null) return '';
    if (value is Map) {
      final oid = value['\$oid'] ?? value['_id'] ?? value['id'];
      if (oid != null) return oid.toString();
    }
    final text = value.toString();
    return text == '{}' ? '' : text;
  }
}
