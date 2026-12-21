class CommentModel {
  final String id;
  final String content; // plain text, HTML removed
  final String actionBy;
  final List<CommentModel> replies;

  const CommentModel({
    this.id = '',
    required this.content,
    required this.actionBy,
    this.replies = const [],
  });

  factory CommentModel.fromJson(Map json) {
    final name = (json['action_by'] ?? '').toString().trim();
    final replies = json['replies'];

    return CommentModel(
      id: (json['id'] ?? '').toString(),
      content: _plainText((json['content'] ?? '').toString()),
      actionBy: name.isEmpty ? 'User' : name,
      replies: replies is List
          ? replies.whereType<Map>().map(CommentModel.fromJson).toList()
          : const [],
    );
  }

  static String _plainText(String html) => html
      .replaceAll(RegExp(r'<br\s*/?>|</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&')
      .trim();
}
