// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:notegit/ffi/native_bridge.dart';
import 'package:notegit/models/note.dart';
import 'note_editor_screen.dart';

class HomeScreen extends StatefulWidget {
  final NativeBridge bridge;

  const HomeScreen({Key? key, required this.bridge}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Notebook> notebooks = [];
  List<Note> notes = [];
  Notebook? selectedNotebook;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadNotebooks();
  }

  Future<void> _loadNotebooks() async {
    setState(() => isLoading = true);
    try {
      final notebooksList = widget.bridge.getAllNotebooks();
      setState(() {
        notebooks = notebooksList
            .map((json) => Notebook.fromJson(json))
            .toList();
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      _showError('Failed to load notebooks: $e');
    }
  }

  Future<void> _loadNotes(String notebookId) async {
    setState(() => isLoading = true);
    try {
      final notesList = widget.bridge.getNotesByNotebook(notebookId);
      setState(() {
        notes = notesList.map((json) => Note.fromJson(json)).toList();
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      _showError('Failed to load notes: $e');
    }
  }

  Future<void> _createNotebook() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Notebook'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Notebook name'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        widget.bridge.createNotebook(result);
        await _loadNotebooks();
      } catch (e) {
        _showError('Failed to create notebook: $e');
      }
    }
  }

  Future<void> _editNotebook(Notebook notebook) async {
    final controller = TextEditingController(text: notebook.name);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Notebook'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Notebook name'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        widget.bridge.updateNotebook(notebook.id, result);
        await _loadNotebooks();
      } catch (e) {
        _showError('Failed to update notebook: $e');
      }
    }
  }

  Future<void> _deleteNotebook(Notebook notebook) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Notebook'),
        content: Text('Are you sure you want to delete "${notebook.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        widget.bridge.deleteNotebook(notebook.id);
        if (selectedNotebook?.id == notebook.id) {
          setState(() {
            selectedNotebook = null;
            notes = [];
          });
        }
        await _loadNotebooks();
      } catch (e) {
        _showError('Failed to delete notebook: $e');
      }
    }
  }

  Future<void> _createNote() async {
    if (selectedNotebook == null) return;

    final note = await Navigator.push<Note>(
      context,
      MaterialPageRoute(
        builder: (context) => NoteEditorScreen(
          bridge: widget.bridge,
          notebookId: selectedNotebook!.id,
        ),
      ),
    );

    if (note != null) {
      await _loadNotes(selectedNotebook!.id);
    }
  }

  Future<void> _editNote(Note note) async {
    final updatedNote = await Navigator.push<Note>(
      context,
      MaterialPageRoute(
        builder: (context) => NoteEditorScreen(
          bridge: widget.bridge,
          notebookId: note.notebookId,
          note: note,
        ),
      ),
    );

    if (updatedNote != null) {
      await _loadNotes(selectedNotebook!.id);
    }
  }

  Future<void> _deleteNote(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Note'),
        content: Text('Are you sure you want to delete "${note.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        widget.bridge.deleteNote(note.id);
        await _loadNotes(selectedNotebook!.id);
      } catch (e) {
        _showError('Failed to delete note: $e');
      }
    }
  }

  Future<void> _backupToGitHub() async {
    try {
      // Export all data
      final data = widget.bridge.exportAllData();

      // Save to git repo
      widget.bridge.gitSaveBackup(data, 'backup.json');

      // Show dialog for commit and push
      await _showGitCommitDialog();
    } catch (e) {
      _showError('Backup failed: $e');
    }
  }

  Future<void> _showGitCommitDialog() async {
    final usernameController = TextEditingController();
    final emailController = TextEditingController();
    final tokenController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('GitHub Sync'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: usernameController,
                decoration: const InputDecoration(labelText: 'GitHub Username'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: tokenController,
                decoration: const InputDecoration(
                  labelText: 'Personal Access Token',
                ),
                obscureText: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sync'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final response = widget.bridge.gitCommitPush(
          'Backup notes',
          usernameController.text,
          emailController.text,
          tokenController.text,
        );

        if (response['success'] == true) {
          _showSuccess('Backup synced to GitHub successfully!');
        } else {
          _showError('Sync failed: ${response['error']}');
        }
      } catch (e) {
        _showError('Sync failed: $e');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(selectedNotebook?.name ?? 'Notes App'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_upload),
            onPressed: _backupToGitHub,
            tooltip: 'Backup to GitHub',
          ),
        ],
      ),
      drawer: Drawer(
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: Theme.of(context).primaryColor),
              child: const Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  'Notebooks',
                  style: TextStyle(color: Colors.white, fontSize: 24),
                ),
              ),
            ),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: notebooks.length,
                      itemBuilder: (context, index) {
                        final notebook = notebooks[index];
                        final isSelected = selectedNotebook?.id == notebook.id;
                        return ListTile(
                          selected: isSelected,
                          title: Text(notebook.name),
                          onTap: () {
                            setState(() => selectedNotebook = notebook);
                            _loadNotes(notebook.id);
                            Navigator.pop(context);
                          },
                          trailing: PopupMenuButton(
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                            onSelected: (value) {
                              if (value == 'edit') {
                                _editNotebook(notebook);
                              } else if (value == 'delete') {
                                _deleteNotebook(notebook);
                              }
                            },
                          ),
                        );
                      },
                    ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('New Notebook'),
              onTap: () {
                Navigator.pop(context);
                _createNotebook();
              },
            ),
          ],
        ),
      ),
      body: selectedNotebook == null
          ? const Center(child: Text('Select a notebook from the drawer'))
          : isLoading
          ? const Center(child: CircularProgressIndicator())
          : notes.isEmpty
          ? const Center(child: Text('No notes. Create one!'))
          : ListView.builder(
              itemCount: notes.length,
              itemBuilder: (context, index) {
                final note = notes[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: ListTile(
                    title: Text(
                      note.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      note.content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _editNote(note),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _deleteNote(note),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: selectedNotebook != null
          ? FloatingActionButton(
              onPressed: _createNote,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
