mod error;

use std::fs;
use std::io::ErrorKind;
use std::os::unix::fs::symlink;
use std::path::PathBuf;

use transition_application::port::profile_store;

pub use error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
struct ProfileLink {
    number: u64,
    target: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ProfileStore {
    directory: PathBuf,
}

impl From<()> for ProfileStore {
    fn from((): ()) -> Self {
        let directory = PathBuf::from("/nix/var/nix/profiles/cymenixos");
        Self { directory }
    }
}

impl From<PathBuf> for ProfileStore {
    fn from(directory: PathBuf) -> Self {
        Self { directory }
    }
}

impl ProfileStore {
    fn directory_error(&self, source: &std::io::Error) -> Error {
        Error {
            path: self.directory.display().to_string(),
            description: source.to_string(),
        }
    }

    fn try_read_profile_links(&self) -> Result<Vec<ProfileLink>, Error> {
        let entries = match fs::read_dir(&self.directory) {
            Ok(entries) => entries,
            Err(source) if source.kind() == ErrorKind::NotFound => return Ok(Vec::new()),
            Err(source) => return Err(self.directory_error(&source)),
        };
        let mut profile_links = Vec::new();
        for entry in entries {
            let entry = entry.map_err(|source| self.directory_error(&source))?;
            let file_name = entry.file_name().to_string_lossy().to_string();
            let Some(number_text) = file_name
                .strip_prefix("machine-")
                .and_then(|remainder| remainder.strip_suffix("-link"))
            else {
                continue;
            };
            let Ok(number) = number_text.parse::<u64>() else {
                continue;
            };
            let entry_path = entry.path();
            let target =
                fs::read_link(&entry_path).map_err(|source| self.directory_error(&source))?;
            let target_text = target.display().to_string();
            profile_links.push(ProfileLink {
                number,
                target: target_text,
            });
        }
        profile_links.sort();
        Ok(profile_links)
    }
}

impl profile_store::ProfileStore for ProfileStore {
    type Error = Error;

    fn try_add_generation(&self, path: &str) -> Result<(), Self::Error> {
        let profile_links = self.try_read_profile_links()?;
        let newest_presence = profile_links
            .last()
            .is_some_and(|profile_link| profile_link.target == path);
        if newest_presence {
            return Ok(());
        }
        let next_number = profile_links
            .last()
            .map_or(1, |profile_link| profile_link.number + 1);
        fs::create_dir_all(&self.directory).map_err(|source| self.directory_error(&source))?;
        let link_path = self.directory.join(format!("machine-{next_number}-link"));
        symlink(path, &link_path).map_err(|source| self.directory_error(&source))?;
        let temporary_path = self.directory.join("machine.cymenixos-link");
        match fs::remove_file(&temporary_path) {
            Ok(()) => {}
            Err(source) if source.kind() == ErrorKind::NotFound => {}
            Err(source) => return Err(self.directory_error(&source)),
        }
        let link_name = format!("machine-{next_number}-link");
        symlink(&link_name, &temporary_path).map_err(|source| self.directory_error(&source))?;
        let profile_path = self.directory.join("machine");
        fs::rename(&temporary_path, &profile_path).map_err(|source| self.directory_error(&source))
    }

    fn try_list_generations(&self) -> Result<Vec<String>, Self::Error> {
        let profile_links = self.try_read_profile_links()?;
        Ok(profile_links
            .into_iter()
            .map(|profile_link| profile_link.target)
            .collect())
    }
}
