// lib/screens/note_editor_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../ffi/native_bridge.dart';
import '../models/note.dart';

class NoteEditorScreen extends StatefulWidget {
  final NativeBridge bridge;
  final String notebookId;
  final Note? note;

  const NoteEditorScreen({
    Key? key,
    required this.bridge,
    required this.notebookId,
    this.note,
  }) : super(key: key);

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  bool _isPreviewMode = false;
  bool _hasUnsavedChanges = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(
      text: widget.note?.content ?? '',
    );

    _titleController.addListener(
      () => setState(() => _hasUnsavedChanges = true),
    );
    _contentController.addListener(
      () => setState(() => _hasUnsavedChanges = true),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (!_hasUnsavedChanges) return true;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unsaved Changes'),
        content: const Text('Do you want to save your changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Discard'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _saveNote();
    }

    return true;
  }

  Future<void> _saveNote() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a title')));
      return;
    }

    try {
      if (widget.note == null) {
        // Create new note
        final result = widget.bridge.createNote(
          widget.notebookId,
          _titleController.text,
          _contentController.text,
        );

        if (result['error'] == null) {
          setState(() => _hasUnsavedChanges = false);
          Navigator.pop(context, Note.fromJson(result));
        } else {
          throw Exception(result['error']);
        }
      } else {
        // Update existing note
        final result = widget.bridge.updateNote(
          widget.note!.id,
          _titleController.text,
          _contentController.text,
        );

        if (result['success'] == true) {
          setState(() => _hasUnsavedChanges = false);
          Navigator.pop(
            context,
            Note(
              id: widget.note!.id,
              notebookId: widget.note!.notebookId,
              title: _titleController.text,
              content: _contentController.text,
              createdAt: widget.note!.createdAt,
              updatedAt: DateTime.now().toIso8601String(),
            ),
          );
        } else {
          throw Exception(result['error']);
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save note: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.note == null ? 'New Note' : 'Edit Note'),
          actions: [
            IconButton(
              icon: Icon(_isPreviewMode ? Icons.edit : Icons.preview),
              onPressed: () => setState(() => _isPreviewMode = !_isPreviewMode),
              tooltip: _isPreviewMode ? 'Edit' : 'Preview',
            ),
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveNote,
              tooltip: 'Save',
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _isPreviewMode ? _buildPreview() : _buildEditor(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditor() {
    return TextField(
      controller: _contentController,
      decoration: const InputDecoration(
        hintText: 'Write your note in Markdown...',
        border: OutlineInputBorder(),
      ),
      maxLines: null,
      expands: true,
      textAlignVertical: TextAlignVertical.top,
      style: const TextStyle(fontFamily: 'monospace'),
    );
  }

  Widget _buildPreview() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(4),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Markdown(
          data: _contentController.text,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          styleSheet: MarkdownStyleSheet(
            h1: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            h2: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            h3: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            p: const TextStyle(fontSize: 16),
            code: const TextStyle(
              fontFamily: 'monospace',
              backgroundColor: Colors.black12,
            ),
          ),
        ),
      ),
    );
  }
}
