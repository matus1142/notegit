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

// lib/models/note.dart
class Note {
  final String id;
  final String notebookId;
  final String title;
  final String content;
  final String createdAt;
  final String updatedAt;

  Note({
    required this.id,
    required this.notebookId,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'],
      notebookId: json['notebook_id'],
      title: json['title'],
      content: json['content'],
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }
}
