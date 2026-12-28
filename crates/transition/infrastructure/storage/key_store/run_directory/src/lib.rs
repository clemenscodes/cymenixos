mod error;

use std::fs;
use std::fs::DirBuilder;
use std::fs::File;
use std::fs::OpenOptions;
use std::fs::Permissions;
use std::io::ErrorKind;
use std::io::Read;
use std::io::Write;
use std::os::unix::fs::DirBuilderExt;
use std::os::unix::fs::OpenOptionsExt;
use std::os::unix::fs::PermissionsExt;
use std::path::Path;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::key_store;
use transition_application::storage::key_presence::KeyPresence;

pub use error::Error;

const KEY_DIRECTORY: &str = "/run/cymenixos/storage";
const KEY_FILE_NAME: &str = "unlocking.key";
const DRAFT_FILE_NAME: &str = "unlocking.key.draft";
const RANDOMNESS_PATH: &str = "/dev/urandom";
const KEY_BYTE_COUNT: usize = 64;
const DIRECTORY_MODE: u32 = 0o700;
const KEY_MODE: u32 = 0o400;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct KeyStore {
    directory: String,
}

impl From<()> for KeyStore {
    fn from((): ()) -> Self {
        let directory = KEY_DIRECTORY.to_owned();
        Self { directory }
    }
}

impl From<String> for KeyStore {
    fn from(directory: String) -> Self {
        Self { directory }
    }
}

impl Layer for KeyStore {
    type Layer = InfrastructureLayer;
}

impl Adapter for KeyStore {}

impl Port for KeyStore {}

impl DrivenPort for KeyStore {}

impl KeyStore {
    fn key_path(&self) -> String {
        format!("{}/{KEY_FILE_NAME}", self.directory)
    }

    fn draft_path(&self) -> String {
        format!("{}/{DRAFT_FILE_NAME}", self.directory)
    }

    fn try_create_directory(&self) -> Result<(), Error> {
        let directory = &self.directory;
        let directory_error = |source: std::io::Error| Error::Directory {
            path: directory.clone(),
            description: source.to_string(),
        };
        DirBuilder::new()
            .recursive(true)
            .mode(DIRECTORY_MODE)
            .create(directory)
            .map_err(directory_error)?;
        let permissions = Permissions::from_mode(DIRECTORY_MODE);
        fs::set_permissions(directory, permissions).map_err(directory_error)
    }
}

fn try_read_randomness() -> Result<[u8; KEY_BYTE_COUNT], Error> {
    let randomness_error = |source: std::io::Error| Error::Randomness {
        path: RANDOMNESS_PATH.to_owned(),
        description: source.to_string(),
    };
    let mut randomness = File::open(RANDOMNESS_PATH).map_err(randomness_error)?;
    let mut key = [0; KEY_BYTE_COUNT];
    randomness.read_exact(&mut key).map_err(randomness_error)?;
    Ok(key)
}

fn try_write_draft(draft_path: &str, key: &[u8]) -> Result<(), Error> {
    let draft_error = |source: std::io::Error| Error::Draft {
        path: draft_path.to_owned(),
        description: source.to_string(),
    };
    match fs::remove_file(draft_path) {
        Ok(()) => {}
        Err(source) if source.kind() == ErrorKind::NotFound => {}
        Err(source) => return Err(draft_error(source)),
    }
    let mut draft = OpenOptions::new()
        .write(true)
        .create_new(true)
        .mode(KEY_MODE)
        .open(draft_path)
        .map_err(draft_error)?;
    draft.write_all(key).map_err(draft_error)?;
    draft.sync_all().map_err(draft_error)
}

impl key_store::KeyStore for KeyStore {
    type Error = Error;

    fn try_read_key(&self) -> Result<KeyPresence, Self::Error> {
        let path = self.key_path();
        let existence = Path::new(&path).try_exists().map_err(|source| Error::Key {
            path: path.clone(),
            description: source.to_string(),
        })?;
        if existence {
            Ok(KeyPresence::Presence { path })
        } else {
            Ok(KeyPresence::Absence)
        }
    }

    fn try_create_key(&self) -> Result<String, Self::Error> {
        self.try_create_directory()?;
        let key = try_read_randomness()?;
        let draft_path = self.draft_path();
        try_write_draft(&draft_path, &key)?;
        let path = self.key_path();
        fs::rename(&draft_path, &path).map_err(|source| Error::Key {
            path: path.clone(),
            description: source.to_string(),
        })?;
        Ok(path)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use key_store::KeyStore as _;

    type Outcome = Result<(), Box<dyn core::error::Error>>;

    fn directory_factory(purpose: &str) -> String {
        let process_identifier = std::process::id();
        let directory_name = format!("cymenixos-key-store-{purpose}-{process_identifier}");
        let directory = std::env::temp_dir().join(directory_name);
        directory.display().to_string()
    }

    #[test]
    fn a_directory_without_a_key_has_no_key() -> Result<(), Error> {
        let directory = directory_factory("absence");
        let key_store = KeyStore::from(directory);

        let presence = key_store.try_read_key()?;

        assert_eq!(presence, KeyPresence::Absence);
        Ok(())
    }

    #[test]
    fn a_created_key_is_64_bytes_only_its_owner_reads() -> Outcome {
        let directory = directory_factory("creation");
        let key_store = KeyStore::from(directory.clone());

        let path = key_store.try_create_key()?;

        let presence = key_store.try_read_key()?;
        let key_metadata = fs::metadata(&path)?;
        let directory_metadata = fs::metadata(&directory)?;
        fs::remove_dir_all(&directory)?;
        let key_mode = key_metadata.permissions().mode() & 0o777;
        let directory_mode = directory_metadata.permissions().mode() & 0o777;
        assert_eq!(presence, KeyPresence::Presence { path });
        assert_eq!(key_metadata.len(), 64);
        assert_eq!(key_mode, 0o400);
        assert_eq!(directory_mode, 0o700);
        Ok(())
    }
}
