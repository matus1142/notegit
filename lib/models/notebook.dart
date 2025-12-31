// lib/models/notebook.dart
class Notebook {
  final String id;
  final String name;
  final String createdAt;
  final String updatedAt;

  Notebook({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Notebook.fromJson(Map<String, dynamic> json) {
    return Notebook(
      id: json['id'],
      name: json['name'],
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }
}
