mod error;
mod store_path_list;

use std::fs;
use std::io::ErrorKind;
use std::io::Write;
use std::path::Path;
use std::process::Command;
use std::process::Output;
use std::process::Stdio;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::closure_store;

pub use error::Error;
use store_path_list::StorePathList;

const NIX_STORE_PROGRAM: &str = "nix-store";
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

fn store_path_absence(store_directory: &Path, store_path: &str) -> Result<bool, Error> {
    let path = Path::new(store_path);
    let base_name = path.file_name().ok_or_else(|| Error::StorePath {
        path: store_path.to_owned(),
    })?;
    let target = store_directory.join(base_name);
    match fs::symlink_metadata(&target) {
        Ok(_) => Ok(false),
        Err(source) if source.kind() == ErrorKind::NotFound => Ok(true),
        Err(source) => Err(file_error(&target, &source)),
    }
}

fn try_read_closure_paths(
    generation: &str,
    closure_directory: Option<&str>,
) -> Result<StorePathList, Error> {
    match closure_directory {
        Some(directory) => try_read_store_paths_file(directory),
        None => try_query_requisites(generation),
    }
}

impl closure_store::ClosureStore for ClosureStore {
    type Error = Error;

    fn try_read_absent_paths(
        &self,
        generation: &str,
        closure_directory: Option<&str>,
        root: &str,
    ) -> Result<Vec<String>, Self::Error> {
        try_create_root_directories(root)?;
        let store_paths = try_read_closure_paths(generation, closure_directory)?;
        let store_directory = Path::new(root).join(STORE_DIRECTORY);
        let mut absent_paths = Vec::new();
        for store_path in store_paths.paths() {
            if store_path_absence(&store_directory, store_path)? {
                absent_paths.push(store_path.clone());
            }
        }
        Ok(absent_paths)
    }

    fn try_register_closure(
        &self,
        generation: &str,
        closure_directory: Option<&str>,
        root: &str,
    ) -> Result<(), Self::Error> {
        let registration = if let Some(directory) = closure_directory {
            try_read_registration_file(directory)?
        } else {
            let store_paths = try_query_requisites(generation)?;
            try_dump_registration(&store_paths)?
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
        Ok(())
    }
}
