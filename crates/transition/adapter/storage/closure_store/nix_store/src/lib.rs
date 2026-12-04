mod copy_outcome;
mod error;
mod store_path_list;

use std::fs;
use std::io::ErrorKind;
use std::io::Write;
use std::path::Path;
use std::process::Command;
use std::process::Output;
use std::process::Stdio;

use domain_driven_design_core::adapter::Adapter;
use domain_driven_design_core::layer::InfrastructureLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::port::DrivenPort;
use domain_driven_design_core::port::Port;
use transition_application::port::storage::closure_store;

use copy_outcome::CopyOutcome;
pub use error::Error;
use store_path_list::StorePathList;

const NIX_STORE_PROGRAM: &str = "nix-store";
const COPY_PROGRAM: &str = "cp";
const STORE_DIRECTORY: &str = "nix/store";
const ROOT_DIRECTORIES: [&str; 8] = [
    "nix/store",
    "proc",
    "sys",
    "dev",
    "run",
    "tmp",
    "etc",
    "var",
];
const STORE_PATHS_FILE_NAME: &str = "store-paths";
const REGISTRATION_FILE_NAME: &str = "registration";
const REQUISITES_OPTIONS: [&str; 2] = ["--query", "--requisites"];
const DUMP_OPTION: &str = "--dump-db";
const ARCHIVE_OPTION: &str = "--archive";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ClosureStore;

impl From<()> for ClosureStore {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for ClosureStore {
    type Layer = InfrastructureLayer;
}

impl Adapter for ClosureStore {}

impl Port for ClosureStore {}

impl DrivenPort for ClosureStore {}

fn invocation_text(program: &str, arguments: &[&str]) -> String {
    let mut words = vec![program];
    words.extend_from_slice(arguments);
    words.join(" ")
}

fn try_capture_output(program: &str, arguments: &[&str], input: &[u8]) -> Result<Vec<u8>, Error> {
    let invocation = invocation_text(program, arguments);
    let mut child = Command::new(program)
        .args(arguments)
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .map_err(|source| Error::Start {
            invocation: invocation.clone(),
            description: source.to_string(),
        })?;
    let input_outcome = match child.stdin.take() {
        Some(mut standard_input) => standard_input.write_all(input),
        None => Ok(()),
    };
    let output = child.wait_with_output().map_err(|source| Error::Start {
        invocation: invocation.clone(),
        description: source.to_string(),
    })?;
    if !output.status.success() {
        return Err(status_error(invocation, &output));
    }
    input_outcome.map_err(|source| Error::Input {
        invocation,
        description: source.to_string(),
    })?;
    Ok(output.stdout)
}

fn status_error(invocation: String, output: &Output) -> Error {
    let status = match output.status.code() {
        Some(code) => code.to_string(),
        None => output.status.to_string(),
    };
    let standard_error = String::from_utf8_lossy(&output.stderr).trim().to_owned();
    Error::Status {
        invocation,
        status,
        standard_error,
    }
}

fn file_error(path: &Path, source: &std::io::Error) -> Error {
    Error::File {
        path: path.display().to_string(),
        description: source.to_string(),
    }
}

fn try_create_root_directories(root: &str) -> Result<(), Error> {
    for directory in ROOT_DIRECTORIES {
        let path = Path::new(root).join(directory);
        fs::create_dir_all(&path).map_err(|source| file_error(&path, &source))?;
    }
    Ok(())
}

fn try_read_store_paths_file(closure_directory: &str) -> Result<StorePathList, Error> {
    let path = Path::new(closure_directory).join(STORE_PATHS_FILE_NAME);
    let text = fs::read_to_string(&path).map_err(|source| file_error(&path, &source))?;
    Ok(StorePathList::from(text.as_str()))
}

fn try_read_registration_file(closure_directory: &str) -> Result<Vec<u8>, Error> {
    let path = Path::new(closure_directory).join(REGISTRATION_FILE_NAME);
    fs::read(&path).map_err(|source| file_error(&path, &source))
}

fn try_query_requisites(generation: &str) -> Result<StorePathList, Error> {
    let mut arguments = REQUISITES_OPTIONS.to_vec();
    arguments.push(generation);
    let output = try_capture_output(NIX_STORE_PROGRAM, &arguments, &[])?;
    let text = String::from_utf8_lossy(&output);
    Ok(StorePathList::from(text.as_ref()))
}

fn try_dump_registration(store_paths: &StorePathList) -> Result<Vec<u8>, Error> {
    let mut arguments = vec![DUMP_OPTION];
    arguments.extend(store_paths.paths().iter().map(String::as_str));
    try_capture_output(NIX_STORE_PROGRAM, &arguments, &[])
}

fn try_copy_store_path(store_path: &str, store_directory: &Path) -> Result<CopyOutcome, Error> {
    let path = Path::new(store_path);
    let base_name = path.file_name().ok_or_else(|| Error::StorePath {
        path: store_path.to_owned(),
    })?;
    let target = store_directory.join(base_name);
    match fs::symlink_metadata(&target) {
        Ok(_) => return Ok(CopyOutcome::Presence),
        Err(source) if source.kind() == ErrorKind::NotFound => {}
        Err(source) => return Err(file_error(&target, &source)),
    }
    let store_directory_text = format!("{}/", store_directory.display());
    let arguments = [ARCHIVE_OPTION, store_path, store_directory_text.as_str()];
    try_capture_output(COPY_PROGRAM, &arguments, &[])?;
    Ok(CopyOutcome::Copy)
}

impl closure_store::ClosureStore for ClosureStore {
    type Error = Error;

    fn try_copy_closure(
        &self,
        generation: &str,
        closure_directory: Option<&str>,
        root: &str,
    ) -> Result<u64, Self::Error> {
        try_create_root_directories(root)?;
        let store_paths = match closure_directory {
            Some(directory) => try_read_store_paths_file(directory)?,
            None => try_query_requisites(generation)?,
        };
        let store_directory = Path::new(root).join(STORE_DIRECTORY);
        let mut copy_count = 0;
        for store_path in store_paths.paths() {
            match try_copy_store_path(store_path, &store_directory)? {
                CopyOutcome::Copy => copy_count += 1,
                CopyOutcome::Presence => {}
            }
        }
        let registration = match closure_directory {
            Some(directory) => try_read_registration_file(directory)?,
            None => try_dump_registration(&store_paths)?,
        };
        let load_arguments = [
            "--store",
            root,
            "--option",
            "build-users-group",
            "",
            "--load-db",
        ];
        try_capture_output(NIX_STORE_PROGRAM, &load_arguments, &registration)?;
        Ok(copy_count)
    }
}
