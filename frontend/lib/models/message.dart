class Message {
  final String id;
  final String from;
  final String? to;
  final String? groupId;
  final String? content;
  final String type; // text, emoji, file
  final String? fileName;
  final String? fileUrl;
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
    required this.timestamp,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['_id'] ?? '',
      from: json['from'],
      to: json['to'],
      groupId: json['groupId'],
      content: json['content'],
      type: json['type'] ?? 'text',
      fileName: json['fileName'],
      fileUrl: json['fileUrl'],
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
    );
  }
}
