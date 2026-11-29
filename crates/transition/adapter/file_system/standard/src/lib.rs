mod error;

use std::fs;
use std::io::ErrorKind;
use std::os::unix::fs::symlink;
use std::path::Path;

use transition_application::port::file_system;
use transition_core_link::link::Link;
use transition_core_link::presence::Presence;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct FileSystem;

impl From<()> for FileSystem {
    fn from((): ()) -> Self {
        Self
    }
}

fn path_error(path: &str, source: &std::io::Error) -> Error {
    Error {
        path: path.to_owned(),
        description: source.to_string(),
    }
}

fn try_create_parent(path: &str) -> Result<(), Error> {
    let file_path = Path::new(path);
    match file_path.parent() {
        Some(parent) => fs::create_dir_all(parent).map_err(|source| path_error(path, &source)),
        None => Ok(()),
    }
}

fn try_remove_leftover(path: &str) -> Result<(), Error> {
    match fs::remove_file(path) {
        Ok(()) => Ok(()),
        Err(source) if source.kind() == ErrorKind::NotFound => Ok(()),
        Err(source) => Err(path_error(path, &source)),
    }
}

impl file_system::FileSystem for FileSystem {
    type Error = Error;

    fn try_read_presence(&self, path: &str) -> Result<Presence, Self::Error> {
        let metadata = match fs::symlink_metadata(path) {
            Ok(metadata) => metadata,
            Err(source) if source.kind() == ErrorKind::NotFound => return Ok(Presence::Absence),
            Err(source) => return Err(path_error(path, &source)),
        };
        if !metadata.file_type().is_symlink() {
            return Ok(Presence::Entry);
        }
        let target_path = fs::read_link(path).map_err(|source| path_error(path, &source))?;
        let target = target_path.display().to_string();
        Ok(Presence::Link { target })
    }

    fn try_place_link(&self, link: &Link) -> Result<(), Self::Error> {
        let path = link.path();
        let target = link.target();
        let temporary_path = format!("{path}.cymenixos-link");
        try_create_parent(path)?;
        try_remove_leftover(&temporary_path)?;
        symlink(target, &temporary_path).map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, path).map_err(|source| path_error(path, &source))
    }

    fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error> {
        try_remove_leftover(path)
    }

    fn try_read_text(&self, path: &str) -> Result<String, Self::Error> {
        fs::read_to_string(path).map_err(|source| path_error(path, &source))
    }

    fn try_copy_file(&self, source: &str, target: &str) -> Result<(), Self::Error> {
        let target_presence = Path::new(target).exists();
        if target_presence {
            return Ok(());
        }
        let temporary_path = format!("{target}.cymenixos-copy");
        try_create_parent(target)?;
        fs::copy(source, &temporary_path).map_err(|error| path_error(source, &error))?;
        fs::rename(&temporary_path, target).map_err(|error| path_error(target, &error))
    }

    fn try_write_text(&self, path: &str, text: &str) -> Result<(), Self::Error> {
        let temporary_path = format!("{path}.cymenixos-text");
        try_create_parent(path)?;
        fs::write(&temporary_path, text).map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, path).map_err(|source| path_error(path, &source))
    }
}
