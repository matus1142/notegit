// lib/ffi/native_bridge.dart
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'dart:convert';

// Type definitions
typedef InitDatabaseNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef InitDatabaseDart = Pointer<Utf8> Function(Pointer<Utf8>);

typedef CreateNotebookNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef CreateNotebookDart = Pointer<Utf8> Function(Pointer<Utf8>);

typedef GetAllNotebooksNative = Pointer<Utf8> Function();
typedef GetAllNotebooksDart = Pointer<Utf8> Function();

typedef UpdateNotebookNative =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>);
typedef UpdateNotebookDart =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>);

typedef DeleteNotebookNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef DeleteNotebookDart = Pointer<Utf8> Function(Pointer<Utf8>);

typedef CreateNoteNative =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>);
typedef CreateNoteDart =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>);

typedef GetNotesByNotebookNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef GetNotesByNotebookDart = Pointer<Utf8> Function(Pointer<Utf8>);

typedef UpdateNoteNative =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>);
typedef UpdateNoteDart =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>);

typedef DeleteNoteNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef DeleteNoteDart = Pointer<Utf8> Function(Pointer<Utf8>);

typedef ExportAllDataNative = Pointer<Utf8> Function();
typedef ExportAllDataDart = Pointer<Utf8> Function();

typedef FreeStringNative = Void Function(Pointer<Utf8>);
typedef FreeStringDart = void Function(Pointer<Utf8>);

// Git sync types
typedef InitGitSyncNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef InitGitSyncDart = Pointer<Utf8> Function(Pointer<Utf8>);

typedef GitInitRepoNative = Pointer<Utf8> Function();
typedef GitInitRepoDart = Pointer<Utf8> Function();

typedef GitCloneNative =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>);
typedef GitCloneDart =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>);

typedef GitCommitPushNative =
    Pointer<Utf8> Function(
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
    );
typedef GitCommitPushDart =
    Pointer<Utf8> Function(
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
      Pointer<Utf8>,
    );

typedef GitPullNative = Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>);
typedef GitPullDart = Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>);

typedef GitSaveBackupNative =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>);
typedef GitSaveBackupDart =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>);

class NativeBridge {
  late final DynamicLibrary _dylib;
  late final InitDatabaseDart _initDatabase;
  late final CreateNotebookDart _createNotebook;
  late final GetAllNotebooksDart _getAllNotebooks;
  late final UpdateNotebookDart _updateNotebook;
  late final DeleteNotebookDart _deleteNotebook;
  late final CreateNoteDart _createNote;
  late final GetNotesByNotebookDart _getNotesByNotebook;
  late final UpdateNoteDart _updateNote;
  late final DeleteNoteDart _deleteNote;
  late final ExportAllDataDart _exportAllData;
  late final FreeStringDart _freeString;

  // Git sync functions
  late final InitGitSyncDart _initGitSync;
  late final GitInitRepoDart _gitInitRepo;
  late final GitCloneDart _gitClone;
  late final GitCommitPushDart _gitCommitPush;
  late final GitPullDart _gitPull;
  late final GitSaveBackupDart _gitSaveBackup;

  NativeBridge() {
    if (Platform.isAndroid) {
      _dylib = DynamicLibrary.open('libnotes_backend.so');
    } else if (Platform.isLinux) {
      _dylib = DynamicLibrary.open('linux/libnotes_backend.so');
    } else if (Platform.isWindows) {
      _dylib = DynamicLibrary.open('notes_backend.dll');
    } else if (Platform.isMacOS) {
      _dylib = DynamicLibrary.open('libnotes_backend.dylib');
    } else {
      throw UnsupportedError('Platform not supported');
    }

    _initDatabase = _dylib.lookupFunction<InitDatabaseNative, InitDatabaseDart>(
      'init_database',
    );
    _createNotebook = _dylib
        .lookupFunction<CreateNotebookNative, CreateNotebookDart>(
          'create_notebook',
        );
    _getAllNotebooks = _dylib
        .lookupFunction<GetAllNotebooksNative, GetAllNotebooksDart>(
          'get_all_notebooks',
        );
    _updateNotebook = _dylib
        .lookupFunction<UpdateNotebookNative, UpdateNotebookDart>(
          'update_notebook',
        );
    _deleteNotebook = _dylib
        .lookupFunction<DeleteNotebookNative, DeleteNotebookDart>(
          'delete_notebook',
        );
    _createNote = _dylib.lookupFunction<CreateNoteNative, CreateNoteDart>(
      'create_note',
    );
    _getNotesByNotebook = _dylib
        .lookupFunction<GetNotesByNotebookNative, GetNotesByNotebookDart>(
          'get_notes_by_notebook',
        );
    _updateNote = _dylib.lookupFunction<UpdateNoteNative, UpdateNoteDart>(
      'update_note',
    );
    _deleteNote = _dylib.lookupFunction<DeleteNoteNative, DeleteNoteDart>(
      'delete_note',
    );
    _exportAllData = _dylib
        .lookupFunction<ExportAllDataNative, ExportAllDataDart>(
          'export_all_data',
        );
    _freeString = _dylib.lookupFunction<FreeStringNative, FreeStringDart>(
      'free_string',
    );

    _initGitSync = _dylib.lookupFunction<InitGitSyncNative, InitGitSyncDart>(
      'notes_init_sync',
    );
    _gitInitRepo = _dylib.lookupFunction<GitInitRepoNative, GitInitRepoDart>(
      'notes_git_init',
    );
    _gitClone = _dylib.lookupFunction<GitCloneNative, GitCloneDart>(
      'notes_git_clone',
    );
    _gitCommitPush = _dylib
        .lookupFunction<GitCommitPushNative, GitCommitPushDart>(
          'notes_git_commit_push',
        );
    _gitPull = _dylib.lookupFunction<GitPullNative, GitPullDart>(
      'notes_git_pull',
    );
    _gitSaveBackup = _dylib
        .lookupFunction<GitSaveBackupNative, GitSaveBackupDart>(
          'notes_git_save_backup',
        );
  }

  String _pointerToString(Pointer<Utf8> ptr) {
    final str = ptr.toDartString();
    _freeString(ptr);
    return str;
  }

  Map<String, dynamic> initDatabase(String dbPath) {
    final pathPtr = dbPath.toNativeUtf8();
    final resultPtr = _initDatabase(pathPtr);
    malloc.free(pathPtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  Map<String, dynamic> createNotebook(String name) {
    final namePtr = name.toNativeUtf8();
    final resultPtr = _createNotebook(namePtr);
    malloc.free(namePtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  List<Map<String, dynamic>> getAllNotebooks() {
    final resultPtr = _getAllNotebooks();
    final jsonList = jsonDecode(_pointerToString(resultPtr)) as List;
    return jsonList.cast<Map<String, dynamic>>();
  }

  Map<String, dynamic> updateNotebook(String id, String name) {
    final idPtr = id.toNativeUtf8();
    final namePtr = name.toNativeUtf8();
    final resultPtr = _updateNotebook(idPtr, namePtr);
    malloc.free(idPtr);
    malloc.free(namePtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  Map<String, dynamic> deleteNotebook(String id) {
    final idPtr = id.toNativeUtf8();
    final resultPtr = _deleteNotebook(idPtr);
    malloc.free(idPtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  Map<String, dynamic> createNote(
    String notebookId,
    String title,
    String content,
  ) {
    final notebookIdPtr = notebookId.toNativeUtf8();
    final titlePtr = title.toNativeUtf8();
    final contentPtr = content.toNativeUtf8();
    final resultPtr = _createNote(notebookIdPtr, titlePtr, contentPtr);
    malloc.free(notebookIdPtr);
    malloc.free(titlePtr);
    malloc.free(contentPtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  List<Map<String, dynamic>> getNotesByNotebook(String notebookId) {
    final notebookIdPtr = notebookId.toNativeUtf8();
    final resultPtr = _getNotesByNotebook(notebookIdPtr);
    malloc.free(notebookIdPtr);
    final jsonList = jsonDecode(_pointerToString(resultPtr)) as List;
    return jsonList.cast<Map<String, dynamic>>();
  }

  Map<String, dynamic> updateNote(String id, String title, String content) {
    final idPtr = id.toNativeUtf8();
    final titlePtr = title.toNativeUtf8();
    final contentPtr = content.toNativeUtf8();
    final resultPtr = _updateNote(idPtr, titlePtr, contentPtr);
    malloc.free(idPtr);
    malloc.free(titlePtr);
    malloc.free(contentPtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  Map<String, dynamic> deleteNote(String id) {
    final idPtr = id.toNativeUtf8();
    final resultPtr = _deleteNote(idPtr);
    malloc.free(idPtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  String exportAllData() {
    final resultPtr = _exportAllData();
    return _pointerToString(resultPtr);
  }

  // Git sync methods
  Map<String, dynamic> initGitSync(String repoPath) {
    final pathPtr = repoPath.toNativeUtf8();
    final resultPtr = _initGitSync(pathPtr);
    malloc.free(pathPtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  Map<String, dynamic> gitInitRepo() {
    final resultPtr = _gitInitRepo();
    return jsonDecode(_pointerToString(resultPtr));
  }

  Map<String, dynamic> gitClone(String url, String username, String token) {
    final urlPtr = url.toNativeUtf8();
    final usernamePtr = username.toNativeUtf8();
    final tokenPtr = token.toNativeUtf8();
    final resultPtr = _gitClone(urlPtr, usernamePtr, tokenPtr);
    malloc.free(urlPtr);
    malloc.free(usernamePtr);
    malloc.free(tokenPtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  Map<String, dynamic> gitCommitPush(
    String message,
    String username,
    String email,
    String token,
  ) {
    final messagePtr = message.toNativeUtf8();
    final usernamePtr = username.toNativeUtf8();
    final emailPtr = email.toNativeUtf8();
    final tokenPtr = token.toNativeUtf8();
    final resultPtr = _gitCommitPush(
      messagePtr,
      usernamePtr,
      emailPtr,
      tokenPtr,
    );
    malloc.free(messagePtr);
    malloc.free(usernamePtr);
    malloc.free(emailPtr);
    malloc.free(tokenPtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  Map<String, dynamic> gitPull(String username, String token) {
    final usernamePtr = username.toNativeUtf8();
    final tokenPtr = token.toNativeUtf8();
    final resultPtr = _gitPull(usernamePtr, tokenPtr);
    malloc.free(usernamePtr);
    malloc.free(tokenPtr);
    return jsonDecode(_pointerToString(resultPtr));
  }

  Map<String, dynamic> gitSaveBackup(String data, String filename) {
    final dataPtr = data.toNativeUtf8();
    final filenamePtr = filename.toNativeUtf8();
    final resultPtr = _gitSaveBackup(dataPtr, filenamePtr);
    malloc.free(dataPtr);
    malloc.free(filenamePtr);
    return jsonDecode(_pointerToString(resultPtr));
  }
}
