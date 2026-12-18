// Add this class at the bottom of lib/data/models/helpdesk_ticket.dart
// Response of GET /helpdesk/agents: { success, data: [ { id, name } ] }

class HelpdeskAgent {
  final String id;
  final String name;

  HelpdeskAgent({required this.id, required this.name});

  factory HelpdeskAgent.fromJson(Map<String, dynamic> json) => HelpdeskAgent(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
  );
}