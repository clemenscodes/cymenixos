mod error;

use std::collections::BTreeMap;
use std::fs;
use std::io::ErrorKind;
use std::os::unix::fs::symlink;
use std::path::PathBuf;

use serde::Deserialize;
use serde::Serialize;
use transition_application::current_generation::CurrentGeneration;
use transition_application::port::state_store;
use transition_core_account::allocation::Allocation;
use transition_core_link::link::Link;
use transition_core_link::link::LinkParts;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize, Serialize)]
struct ManagedLink {
    path: String,
    target: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct StateStore {
    state_directory: PathBuf,
    runtime_directory: PathBuf,
}

impl From<()> for StateStore {
    fn from((): ()) -> Self {
        let state_directory = PathBuf::from("/var/lib/cymenixos");
        let runtime_directory = PathBuf::from("/run/cymenixos");
        Self {
            state_directory,
            runtime_directory,
        }
    }
}

fn path_error(path: &std::path::Path, description: &impl core::fmt::Display) -> Error {
    Error {
        path: path.display().to_string(),
        description: description.to_string(),
    }
}

impl StateStore {
    fn try_read_document<T: for<'de> Deserialize<'de> + Default>(
        &self,
        name: &str,
    ) -> Result<T, Error> {
        let path = self.state_directory.join(name);
        let text = match fs::read_to_string(&path) {
            Ok(text) => text,
            Err(source) if source.kind() == ErrorKind::NotFound => return Ok(T::default()),
            Err(source) => return Err(path_error(&path, &source)),
        };
        serde_json::from_str(&text).map_err(|source| path_error(&path, &source))
    }

    fn try_write_document<T: Serialize>(&self, name: &str, document: &T) -> Result<(), Error> {
        let path = self.state_directory.join(name);
        let temporary_path = self.state_directory.join(format!("{name}.cymenixos-state"));
        fs::create_dir_all(&self.state_directory)
            .map_err(|source| path_error(&self.state_directory, &source))?;
        let text =
            serde_json::to_string_pretty(document).map_err(|source| path_error(&path, &source))?;
        fs::write(&temporary_path, text).map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, &path).map_err(|source| path_error(&path, &source))
    }
}

impl state_store::StateStore for StateStore {
    type Error = Error;

    fn try_read_managed_links(&self) -> Result<Vec<Link>, Self::Error> {
        let documents: Vec<ManagedLink> = self.try_read_document("configuration.json")?;
        let links = documents
            .into_iter()
            .map(|document| {
                let ManagedLink { path, target } = document;
                Link::from(LinkParts { path, target })
            })
            .collect();
        Ok(links)
    }

    fn try_write_managed_links(&self, links: &[Link]) -> Result<(), Self::Error> {
        let documents: Vec<ManagedLink> = links
            .iter()
            .map(|link| ManagedLink {
                path: link.path().to_owned(),
                target: link.target().to_owned(),
            })
            .collect();
        self.try_write_document("configuration.json", &documents)
    }

    fn try_read_allocation(&self) -> Result<Allocation, Self::Error> {
        let identifiers: BTreeMap<String, u32> = self.try_read_document("allocation.json")?;
        Ok(Allocation::from(identifiers))
    }

    fn try_write_allocation(&self, allocation: &Allocation) -> Result<(), Self::Error> {
        let identifiers = allocation.identifiers();
        self.try_write_document("allocation.json", identifiers)
    }

    fn try_read_current_generation(&self) -> Result<CurrentGeneration, Self::Error> {
        let path = self.runtime_directory.join("generation");
        match fs::read_link(&path) {
            Ok(target) => {
                let target_text = target.display().to_string();
                Ok(CurrentGeneration::Presence { path: target_text })
            }
            Err(source) if source.kind() == ErrorKind::NotFound => Ok(CurrentGeneration::Absence),
            Err(source) => Err(path_error(&path, &source)),
        }
    }

    fn try_mark_current_generation(&self, path: &str) -> Result<(), Self::Error> {
        let link_path = self.runtime_directory.join("generation");
        let temporary_path = self.runtime_directory.join("generation.cymenixos-link");
        fs::create_dir_all(&self.runtime_directory)
            .map_err(|source| path_error(&self.runtime_directory, &source))?;
        match fs::remove_file(&temporary_path) {
            Ok(()) => {}
            Err(source) if source.kind() == ErrorKind::NotFound => {}
            Err(source) => return Err(path_error(&temporary_path, &source)),
        }
        symlink(path, &temporary_path).map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, &link_path).map_err(|source| path_error(&link_path, &source))
    }
}
