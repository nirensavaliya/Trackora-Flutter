class ReactionModel {
  final String type; // like, love, laugh, clap, insightful, thinking
  final String actionBy;

  const ReactionModel({required this.type, required this.actionBy});

  factory ReactionModel.fromJson(Map json) {
    final name = (json['action_by'] ?? '').toString().trim();

    return ReactionModel(
      type: (json['reaction_type'] ?? '').toString(),
      actionBy: name.isEmpty ? 'User' : name,
    );
  }
}