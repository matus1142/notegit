// lib.rs
use rusqlite::{Connection, Result as SqlResult};
use serde::{Deserialize, Serialize};
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::path::PathBuf;
use std::sync::Mutex;
use uuid::Uuid;
use chrono::Utc;

mod github_sync;

// Data Models
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct Notebook {
    pub id: String,
    pub name: String,
    pub created_at: String,
    pub updated_at: String,
}

#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct Note {
    pub id: String,
    pub notebook_id: String,
    pub title: String,
    pub content: String,
    pub created_at: String,
    pub updated_at: String,
}

// Database Manager
pub struct Database {
    conn: Mutex<Connection>,
}

impl Database {
    pub fn new(db_path: &str) -> Result<Self, String> {
        let conn = Connection::open(db_path)
            .map_err(|e| format!("Failed to open database: {}", e))?;
        
        let db = Database {
            conn: Mutex::new(conn),
        };
        
        db.init_tables()?;
        Ok(db)
    }

    fn init_tables(&self) -> Result<(), String> {
        let conn = self.conn.lock().unwrap();
        
        conn.execute(
            "CREATE TABLE IF NOT EXISTS notebooks (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            )",
            [],
        ).map_err(|e| format!("Failed to create notebooks table: {}", e))?;

        conn.execute(
            "CREATE TABLE IF NOT EXISTS notes (
                id TEXT PRIMARY KEY,
                notebook_id TEXT NOT NULL,
                title TEXT NOT NULL,
                content TEXT NOT NULL,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL,
                FOREIGN KEY (notebook_id) REFERENCES notebooks (id) ON DELETE CASCADE
            )",
            [],
        ).map_err(|e| format!("Failed to create notes table: {}", e))?;

        Ok(())
    }

    // Notebook operations
    pub fn create_notebook(&self, name: &str) -> Result<Notebook, String> {
        let notebook = Notebook {
            id: Uuid::new_v4().to_string(),
            name: name.to_string(),
            created_at: Utc::now().to_rfc3339(),
            updated_at: Utc::now().to_rfc3339(),
        };

        let conn = self.conn.lock().unwrap();
        conn.execute(
            "INSERT INTO notebooks (id, name, created_at, updated_at) VALUES (?1, ?2, ?3, ?4)",
            [&notebook.id, &notebook.name, &notebook.created_at, &notebook.updated_at],
        ).map_err(|e| format!("Failed to insert notebook: {}", e))?;

        Ok(notebook)
    }

    pub fn get_all_notebooks(&self) -> Result<Vec<Notebook>, String> {
        let conn = self.conn.lock().unwrap();
        let mut stmt = conn
            .prepare("SELECT id, name, created_at, updated_at FROM notebooks ORDER BY updated_at DESC")
            .map_err(|e| format!("Failed to prepare statement: {}", e))?;

        let notebooks = stmt
            .query_map([], |row| {
                Ok(Notebook {
                    id: row.get(0)?,
                    name: row.get(1)?,
                    created_at: row.get(2)?,
                    updated_at: row.get(3)?,
                })
            })
            .map_err(|e| format!("Failed to query notebooks: {}", e))?
            .collect::<SqlResult<Vec<_>>>()
            .map_err(|e| format!("Failed to collect notebooks: {}", e))?;

        Ok(notebooks)
    }

    pub fn update_notebook(&self, id: &str, name: &str) -> Result<(), String> {
        let conn = self.conn.lock().unwrap();
        let updated_at = Utc::now().to_rfc3339();
        
        conn.execute(
            "UPDATE notebooks SET name = ?1, updated_at = ?2 WHERE id = ?3",
            [name, &updated_at, id],
        ).map_err(|e| format!("Failed to update notebook: {}", e))?;

        Ok(())
    }

    pub fn delete_notebook(&self, id: &str) -> Result<(), String> {
        let conn = self.conn.lock().unwrap();
        
        conn.execute("DELETE FROM notebooks WHERE id = ?1", [id])
            .map_err(|e| format!("Failed to delete notebook: {}", e))?;

        Ok(())
    }

    // Note operations
    pub fn create_note(&self, notebook_id: &str, title: &str, content: &str) -> Result<Note, String> {
        let note = Note {
            id: Uuid::new_v4().to_string(),
            notebook_id: notebook_id.to_string(),
            title: title.to_string(),
            content: content.to_string(),
            created_at: Utc::now().to_rfc3339(),
            updated_at: Utc::now().to_rfc3339(),
        };

        let conn = self.conn.lock().unwrap();
        conn.execute(
            "INSERT INTO notes (id, notebook_id, title, content, created_at, updated_at) VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
            [&note.id, &note.notebook_id, &note.title, &note.content, &note.created_at, &note.updated_at],
        ).map_err(|e| format!("Failed to insert note: {}", e))?;

        Ok(note)
    }

    pub fn get_notes_by_notebook(&self, notebook_id: &str) -> Result<Vec<Note>, String> {
        let conn = self.conn.lock().unwrap();
        let mut stmt = conn
            .prepare("SELECT id, notebook_id, title, content, created_at, updated_at FROM notes WHERE notebook_id = ?1 ORDER BY updated_at DESC")
            .map_err(|e| format!("Failed to prepare statement: {}", e))?;

        let notes = stmt
            .query_map([notebook_id], |row| {
                Ok(Note {
                    id: row.get(0)?,
                    notebook_id: row.get(1)?,
                    title: row.get(2)?,
                    content: row.get(3)?,
                    created_at: row.get(4)?,
                    updated_at: row.get(5)?,
                })
            })
            .map_err(|e| format!("Failed to query notes: {}", e))?
            .collect::<SqlResult<Vec<_>>>()
            .map_err(|e| format!("Failed to collect notes: {}", e))?;

        Ok(notes)
    }

    pub fn update_note(&self, id: &str, title: &str, content: &str) -> Result<(), String> {
        let conn = self.conn.lock().unwrap();
        let updated_at = Utc::now().to_rfc3339();
        
        conn.execute(
            "UPDATE notes SET title = ?1, content = ?2, updated_at = ?3 WHERE id = ?4",
            [title, content, &updated_at, id],
        ).map_err(|e| format!("Failed to update note: {}", e))?;

        Ok(())
    }

    pub fn delete_note(&self, id: &str) -> Result<(), String> {
        let conn = self.conn.lock().unwrap();
        
        conn.execute("DELETE FROM notes WHERE id = ?1", [id])
            .map_err(|e| format!("Failed to delete note: {}", e))?;

        Ok(())
    }

    pub fn export_all_data(&self) -> Result<String, String> {
        let notebooks = self.get_all_notebooks()?;
        let mut export_data = Vec::new();

        for notebook in notebooks {
            let notes = self.get_notes_by_notebook(&notebook.id)?;
            export_data.push(serde_json::json!({
                "notebook": notebook,
                "notes": notes,
            }));
        }

        serde_json::to_string_pretty(&export_data)
            .map_err(|e| format!("Failed to serialize data: {}", e))
    }
}

// FFI Functions
static mut DB: Option<Database> = None;

#[no_mangle]
pub extern "C" fn init_database(db_path: *const c_char) -> *mut c_char {
    let c_str = unsafe { CStr::from_ptr(db_path) };
    let path_str = match c_str.to_str() {
        Ok(s) => s,
        Err(_) => return CString::new("{\"error\":\"Invalid UTF-8\"}").unwrap().into_raw(),
    };

    match Database::new(path_str) {
        Ok(db) => {
            unsafe { DB = Some(db) };
            CString::new("{\"success\":true}").unwrap().into_raw()
        }
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn create_notebook(name: *const c_char) -> *mut c_char {
    let db = unsafe { DB.as_ref().unwrap() };
    let c_str = unsafe { CStr::from_ptr(name) };
    let name_str = c_str.to_str().unwrap();

    match db.create_notebook(name_str) {
        Ok(notebook) => {
            let json = serde_json::to_string(&notebook).unwrap();
            CString::new(json).unwrap().into_raw()
        }
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn get_all_notebooks() -> *mut c_char {
    let db = unsafe { DB.as_ref().unwrap() };
    
    match db.get_all_notebooks() {
        Ok(notebooks) => {
            let json = serde_json::to_string(&notebooks).unwrap();
            CString::new(json).unwrap().into_raw()
        }
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn update_notebook(id: *const c_char, name: *const c_char) -> *mut c_char {
    let db = unsafe { DB.as_ref().unwrap() };
    let id_str = unsafe { CStr::from_ptr(id).to_str().unwrap() };
    let name_str = unsafe { CStr::from_ptr(name).to_str().unwrap() };

    match db.update_notebook(id_str, name_str) {
        Ok(_) => CString::new("{\"success\":true}").unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn delete_notebook(id: *const c_char) -> *mut c_char {
    let db = unsafe { DB.as_ref().unwrap() };
    let id_str = unsafe { CStr::from_ptr(id).to_str().unwrap() };

    match db.delete_notebook(id_str) {
        Ok(_) => CString::new("{\"success\":true}").unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn create_note(notebook_id: *const c_char, title: *const c_char, content: *const c_char) -> *mut c_char {
    let db = unsafe { DB.as_ref().unwrap() };
    let notebook_id_str = unsafe { CStr::from_ptr(notebook_id).to_str().unwrap() };
    let title_str = unsafe { CStr::from_ptr(title).to_str().unwrap() };
    let content_str = unsafe { CStr::from_ptr(content).to_str().unwrap() };

    match db.create_note(notebook_id_str, title_str, content_str) {
        Ok(note) => {
            let json = serde_json::to_string(&note).unwrap();
            CString::new(json).unwrap().into_raw()
        }
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn get_notes_by_notebook(notebook_id: *const c_char) -> *mut c_char {
    let db = unsafe { DB.as_ref().unwrap() };
    let notebook_id_str = unsafe { CStr::from_ptr(notebook_id).to_str().unwrap() };

    match db.get_notes_by_notebook(notebook_id_str) {
        Ok(notes) => {
            let json = serde_json::to_string(&notes).unwrap();
            CString::new(json).unwrap().into_raw()
        }
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn update_note(id: *const c_char, title: *const c_char, content: *const c_char) -> *mut c_char {
    let db = unsafe { DB.as_ref().unwrap() };
    let id_str = unsafe { CStr::from_ptr(id).to_str().unwrap() };
    let title_str = unsafe { CStr::from_ptr(title).to_str().unwrap() };
    let content_str = unsafe { CStr::from_ptr(content).to_str().unwrap() };

    match db.update_note(id_str, title_str, content_str) {
        Ok(_) => CString::new("{\"success\":true}").unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn delete_note(id: *const c_char) -> *mut c_char {
    let db = unsafe { DB.as_ref().unwrap() };
    let id_str = unsafe { CStr::from_ptr(id).to_str().unwrap() };

    match db.delete_note(id_str) {
        Ok(_) => CString::new("{\"success\":true}").unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn export_all_data() -> *mut c_char {
    let db = unsafe { DB.as_ref().unwrap() };
    
    match db.export_all_data() {
        Ok(data) => CString::new(data).unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn free_string(s: *mut c_char) {
    unsafe {
        if !s.is_null() {
            let _ = CString::from_raw(s);
        }
    }
}