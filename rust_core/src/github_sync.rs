// github_sync.rs
use git2::{Repository, Signature, IndexAddOption, Cred, RemoteCallbacks, PushOptions};
use std::path::{Path, PathBuf};
use std::fs;

pub struct GitHubSync {
    repo_path: PathBuf,
    repo: Option<Repository>,
}

impl GitHubSync {
    pub fn new(repo_path: &str) -> Result<Self, String> {
        let path = PathBuf::from(repo_path);
        
        let repo = if path.join(".git").exists() {
            Some(Repository::open(&path)
                .map_err(|e| format!("Failed to open repository: {}", e))?)
        } else {
            None
        };

        Ok(GitHubSync {
            repo_path: path,
            repo,
        })
    }

    pub fn init_repo(&mut self) -> Result<(), String> {
        if self.repo.is_none() {
            fs::create_dir_all(&self.repo_path)
                .map_err(|e| format!("Failed to create directory: {}", e))?;
            
            let repo = Repository::init(&self.repo_path)
                .map_err(|e| format!("Failed to initialize repository: {}", e))?;
            
            self.repo = Some(repo);
        }
        Ok(())
    }

    pub fn clone_repo(&mut self, url: &str, username: &str, token: &str) -> Result<(), String> {
        fs::create_dir_all(&self.repo_path)
            .map_err(|e| format!("Failed to create directory: {}", e))?;

        let mut callbacks = RemoteCallbacks::new();
        callbacks.credentials(|_url, _username_from_url, _allowed_types| {
            Cred::userpass_plaintext(username, token)
        });

        let mut fetch_options = git2::FetchOptions::new();
        fetch_options.remote_callbacks(callbacks);

        let mut builder = git2::build::RepoBuilder::new();
        builder.fetch_options(fetch_options);

        let repo = builder
            .clone(url, &self.repo_path)
            .map_err(|e| format!("Failed to clone repository: {}", e))?;

        self.repo = Some(repo);
        Ok(())
    }

    pub fn commit_and_push(&self, message: &str, username: &str, email: &str, token: &str) -> Result<(), String> {
        let repo = self.repo.as_ref()
            .ok_or("Repository not initialized")?;

        // Add all files
        let mut index = repo.index()
            .map_err(|e| format!("Failed to get index: {}", e))?;
        
        index.add_all(["*"].iter(), IndexAddOption::DEFAULT, None)
            .map_err(|e| format!("Failed to add files: {}", e))?;
        
        index.write()
            .map_err(|e| format!("Failed to write index: {}", e))?;

        // Create tree
        let tree_id = index.write_tree()
            .map_err(|e| format!("Failed to write tree: {}", e))?;
        
        let tree = repo.find_tree(tree_id)
            .map_err(|e| format!("Failed to find tree: {}", e))?;

        // Get parent commit
        let parent_commit = match repo.head() {
            Ok(head) => Some(head.peel_to_commit()
                .map_err(|e| format!("Failed to get parent commit: {}", e))?),
            Err(_) => None,
        };

        // Create signature
        let signature = Signature::now(username, email)
            .map_err(|e| format!("Failed to create signature: {}", e))?;

        // Commit
        let parents = match &parent_commit {
            Some(commit) => vec![commit],
            None => vec![],
        };

        repo.commit(
            Some("HEAD"),
            &signature,
            &signature,
            message,
            &tree,
            &parents,
        ).map_err(|e| format!("Failed to commit: {}", e))?;

        // Push
        let mut remote = repo.find_remote("origin")
            .map_err(|e| format!("Failed to find remote: {}", e))?;

        let mut callbacks = RemoteCallbacks::new();
        callbacks.credentials(|_url, username_from_url, _allowed_types| {
            Cred::userpass_plaintext(username_from_url.unwrap_or(username), token)
        });

        let mut push_options = PushOptions::new();
        push_options.remote_callbacks(callbacks);

        remote.push(&["refs/heads/main:refs/heads/main"], Some(&mut push_options))
            .map_err(|e| format!("Failed to push: {}", e))?;

        Ok(())
    }

    pub fn pull(&self, username: &str, token: &str) -> Result<(), String> {
        let repo = self.repo.as_ref()
            .ok_or("Repository not initialized")?;

        let mut remote = repo.find_remote("origin")
            .map_err(|e| format!("Failed to find remote: {}", e))?;

        let mut callbacks = RemoteCallbacks::new();
        callbacks.credentials(|_url, username_from_url, _allowed_types| {
            Cred::userpass_plaintext(username_from_url.unwrap_or(username), token)
        });

        let mut fetch_options = git2::FetchOptions::new();
        fetch_options.remote_callbacks(callbacks);

        remote.fetch(&["main"], Some(&mut fetch_options), None)
            .map_err(|e| format!("Failed to fetch: {}", e))?;

        // Merge
        let fetch_head = repo.find_reference("FETCH_HEAD")
            .map_err(|e| format!("Failed to find FETCH_HEAD: {}", e))?;
        
        let fetch_commit = repo.reference_to_annotated_commit(&fetch_head)
            .map_err(|e| format!("Failed to get commit: {}", e))?;

        let analysis = repo.merge_analysis(&[&fetch_commit])
            .map_err(|e| format!("Failed to analyze merge: {}", e))?;

        if analysis.0.is_up_to_date() {
            return Ok(());
        } else if analysis.0.is_fast_forward() {
            let refname = "refs/heads/main";
            let mut reference = repo.find_reference(refname)
                .map_err(|e| format!("Failed to find reference: {}", e))?;
            
            reference.set_target(fetch_commit.id(), "Fast-forward")
                .map_err(|e| format!("Failed to fast-forward: {}", e))?;
            
            repo.set_head(refname)
                .map_err(|e| format!("Failed to set head: {}", e))?;
            
            repo.checkout_head(Some(git2::build::CheckoutBuilder::default().force()))
                .map_err(|e| format!("Failed to checkout: {}", e))?;
        }

        Ok(())
    }

    pub fn save_backup(&self, data: &str, filename: &str) -> Result<(), String> {
        let file_path = self.repo_path.join(filename);
        fs::write(file_path, data)
            .map_err(|e| format!("Failed to write backup file: {}", e))
    }
}

// FFI functions for GitHub sync
use std::ffi::{CStr, CString};
use std::os::raw::c_char;

static mut GIT_SYNC: Option<GitHubSync> = None;

#[no_mangle]
pub extern "C" fn notes_init_sync(repo_path: *const c_char) -> *mut c_char {
    let c_str = unsafe { CStr::from_ptr(repo_path) };
    let path_str = c_str.to_str().unwrap();

    match GitHubSync::new(path_str) {
        Ok(sync) => {
            unsafe { GIT_SYNC = Some(sync) };
            CString::new("{\"success\":true}").unwrap().into_raw()
        }
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn notes_git_init() -> *mut c_char {
    let sync = unsafe { GIT_SYNC.as_mut().unwrap() };
    
    match sync.init_repo() {
        Ok(_) => CString::new("{\"success\":true}").unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn notes_git_clone(url: *const c_char, username: *const c_char, token: *const c_char) -> *mut c_char {
    let sync = unsafe { GIT_SYNC.as_mut().unwrap() };
    let url_str = unsafe { CStr::from_ptr(url).to_str().unwrap() };
    let username_str = unsafe { CStr::from_ptr(username).to_str().unwrap() };
    let token_str = unsafe { CStr::from_ptr(token).to_str().unwrap() };

    match sync.clone_repo(url_str, username_str, token_str) {
        Ok(_) => CString::new("{\"success\":true}").unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn notes_git_commit_push(message: *const c_char, username: *const c_char, 
                                   email: *const c_char, token: *const c_char) -> *mut c_char {
    let sync = unsafe { GIT_SYNC.as_ref().unwrap() };
    let message_str = unsafe { CStr::from_ptr(message).to_str().unwrap() };
    let username_str = unsafe { CStr::from_ptr(username).to_str().unwrap() };
    let email_str = unsafe { CStr::from_ptr(email).to_str().unwrap() };
    let token_str = unsafe { CStr::from_ptr(token).to_str().unwrap() };

    match sync.commit_and_push(message_str, username_str, email_str, token_str) {
        Ok(_) => CString::new("{\"success\":true}").unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn notes_git_pull(username: *const c_char, token: *const c_char) -> *mut c_char {
    let sync = unsafe { GIT_SYNC.as_ref().unwrap() };
    let username_str = unsafe { CStr::from_ptr(username).to_str().unwrap() };
    let token_str = unsafe { CStr::from_ptr(token).to_str().unwrap() };

    match sync.pull(username_str, token_str) {
        Ok(_) => CString::new("{\"success\":true}").unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}

#[no_mangle]
pub extern "C" fn notes_git_save_backup(data: *const c_char, filename: *const c_char) -> *mut c_char {
    let sync = unsafe { GIT_SYNC.as_ref().unwrap() };
    let data_str = unsafe { CStr::from_ptr(data).to_str().unwrap() };
    let filename_str = unsafe { CStr::from_ptr(filename).to_str().unwrap() };

    match sync.save_backup(data_str, filename_str) {
        Ok(_) => CString::new("{\"success\":true}").unwrap().into_raw(),
        Err(e) => {
            let error = serde_json::json!({"error": e}).to_string();
            CString::new(error).unwrap().into_raw()
        }
    }
}