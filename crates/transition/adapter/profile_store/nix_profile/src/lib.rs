mod error;
mod profile_link;

use std::fs;
use std::io::ErrorKind;
use std::os::unix::fs::symlink;
use std::path::PathBuf;

use transition_application::machine_root::MachineRoot;
use transition_application::port::profile_store;

pub use error::Error;
use error::parts::ErrorParts;
use profile_link::ProfileLink;
use profile_link::parts::ProfileLinkParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ProfileStore {
    directory: PathBuf,
}

const PROFILE_DIRECTORY: &str = "/nix/var/nix/profiles/cymenixos";

impl From<MachineRoot> for ProfileStore {
    fn from(root: MachineRoot) -> Self {
        let directory_path = root.location_path(PROFILE_DIRECTORY);
        let directory = PathBuf::from(directory_path);
        Self { directory }
    }
}

impl ProfileStore {
    fn directory_error(&self, description: &impl core::fmt::Display) -> Error {
        Error::from(ErrorParts {
            path: self.directory.display().to_string(),
            description: description.to_string(),
        })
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
            let Some(ordinal_text) = file_name
                .strip_prefix("machine-")
                .and_then(|remainder| remainder.strip_suffix("-link"))
            else {
                continue;
            };
            let ordinal_form = !ordinal_text.is_empty()
                && ordinal_text
                    .chars()
                    .all(|character| character.is_ascii_digit());
            if !ordinal_form {
                continue;
            }
            let ordinal = ordinal_text.parse::<u64>().map_err(|source| {
                let description = format!("link {file_name}: no ordinal: {source}");
                self.directory_error(&description)
            })?;
            let entry_path = entry.path();
            let target =
                fs::read_link(&entry_path).map_err(|source| self.directory_error(&source))?;
            let target_text = target.display().to_string();
            let parts = ProfileLinkParts {
                ordinal,
                target: target_text,
            };
            profile_links.push(ProfileLink::from(parts));
        }
        profile_links.sort();
        Ok(profile_links)
    }

    fn try_remove_links(&self, profile_links: &[ProfileLink], path: &str) -> Result<(), Error> {
        for profile_link in profile_links {
            if profile_link.target() != path {
                continue;
            }
            let link_name = format!("machine-{}-link", profile_link.ordinal());
            let link_path = self.directory.join(link_name);
            fs::remove_file(&link_path).map_err(|source| self.directory_error(&source))?;
        }
        Ok(())
    }
}

impl profile_store::ProfileStore for ProfileStore {
    type Error = Error;

    fn try_add_generation(&self, path: &str) -> Result<(), Self::Error> {
        let profile_links = self.try_read_profile_links()?;
        let newest_presence = profile_links
            .last()
            .is_some_and(|profile_link| profile_link.target() == path);
        if newest_presence {
            return Ok(());
        }
        let next_ordinal = profile_links
            .last()
            .map_or(1, |profile_link| profile_link.ordinal() + 1);
        fs::create_dir_all(&self.directory).map_err(|source| self.directory_error(&source))?;
        let link_name = format!("machine-{next_ordinal}-link");
        let link_path = self.directory.join(&link_name);
        symlink(path, &link_path).map_err(|source| self.directory_error(&source))?;
        let temporary_path = self.directory.join("machine.cymenixos-link");
        match fs::remove_file(&temporary_path) {
            Ok(()) => {}
            Err(source) if source.kind() == ErrorKind::NotFound => {}
            Err(source) => return Err(self.directory_error(&source)),
        }
        symlink(&link_name, &temporary_path).map_err(|source| self.directory_error(&source))?;
        let profile_path = self.directory.join("machine");
        fs::rename(&temporary_path, &profile_path)
            .map_err(|source| self.directory_error(&source))?;
        self.try_remove_links(&profile_links, path)
    }

    fn try_list_generations(&self) -> Result<Vec<String>, Self::Error> {
        let profile_links = self.try_read_profile_links()?;
        let mut generations: Vec<String> = Vec::new();
        for profile_link in &profile_links {
            let target = profile_link.target();
            generations.retain(|generation| generation != target);
            generations.push(target.to_owned());
        }
        Ok(generations)
    }

    fn try_read_generation_ordinal(&self, path: &str) -> Result<Option<u64>, Self::Error> {
        let profile_links = self.try_read_profile_links()?;
        Ok(profile_links
            .iter()
            .rev()
            .find(|profile_link| profile_link.target() == path)
            .map(ProfileLink::ordinal))
    }

    fn try_remove_generation(&self, path: &str) -> Result<(), Self::Error> {
        let profile_links = self.try_read_profile_links()?;
        let Some((newest, older)) = profile_links.split_last() else {
            return Ok(());
        };
        if newest.target() == path {
            return Ok(());
        }
        self.try_remove_links(older, path)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use profile_store::ProfileStore as _;

    fn try_create_store(name: &str) -> Result<ProfileStore, Error> {
        let process_identifier = std::process::id();
        let directory_name = format!("cymenixos_profile_store_{process_identifier}_{name}");
        let temporary_directory = std::env::temp_dir();
        let directory = temporary_directory.join(directory_name);
        let store = ProfileStore { directory };
        match fs::remove_dir_all(&store.directory) {
            Ok(()) => Ok(store),
            Err(source) if source.kind() == ErrorKind::NotFound => Ok(store),
            Err(source) => Err(store.directory_error(&source)),
        }
    }

    #[test]
    fn every_generation_is_a_numbered_link_and_the_profile_names_the_newest() -> Result<(), Error> {
        let store = try_create_store("numbering")?;

        let first = store.try_add_generation("/nix/store/a-generation");
        let second = store.try_add_generation("/nix/store/b-generation");

        let profile_path = store.directory.join("machine");
        let profile =
            fs::read_link(&profile_path).map_err(|source| store.directory_error(&source))?;
        let expectation = vec![
            "/nix/store/a-generation".to_owned(),
            "/nix/store/b-generation".to_owned(),
        ];
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(store.try_list_generations(), Ok(expectation));
        assert_eq!(profile, PathBuf::from("machine-2-link"));
        Ok(())
    }

    #[test]
    fn a_profile_below_a_root_retains_its_links_below_that_root() -> Result<(), Error> {
        let process_identifier = std::process::id();
        let directory_name = format!("cymenixos_profile_store_{process_identifier}_root");
        let temporary_directory = std::env::temp_dir();
        let root_directory = temporary_directory.join(directory_name);
        let root_path = root_directory.display().to_string();
        let root = MachineRoot::Directory { path: root_path };
        let store = ProfileStore::from(root);
        match fs::remove_dir_all(&root_directory) {
            Ok(()) => {}
            Err(source) if source.kind() == ErrorKind::NotFound => {}
            Err(source) => return Err(store.directory_error(&source)),
        }

        let addition = store.try_add_generation("/nix/store/a-generation");

        let link_path = root_directory.join("nix/var/nix/profiles/cymenixos/machine-1-link");
        let link = fs::read_link(&link_path).map_err(|source| store.directory_error(&source))?;
        assert_eq!(addition, Ok(()));
        assert_eq!(link, PathBuf::from("/nix/store/a-generation"));
        Ok(())
    }

    #[test]
    fn a_generation_equal_to_the_newest_adds_no_link() -> Result<(), Error> {
        let store = try_create_store("sameness")?;
        let first = store.try_add_generation("/nix/store/a-generation");

        let second = store.try_add_generation("/nix/store/a-generation");

        let expectation = vec!["/nix/store/a-generation".to_owned()];
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(store.try_list_generations(), Ok(expectation));
        Ok(())
    }

    #[test]
    fn a_removed_generation_leaves_the_profile_and_the_newest_stays() -> Result<(), Error> {
        let store = try_create_store("removal")?;
        let first = store.try_add_generation("/nix/store/a-generation");
        let second = store.try_add_generation("/nix/store/b-generation");

        let removal = store.try_remove_generation("/nix/store/a-generation");
        let newest_removal = store.try_remove_generation("/nix/store/b-generation");

        let expectation = vec!["/nix/store/b-generation".to_owned()];
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(removal, Ok(()));
        assert_eq!(newest_removal, Ok(()));
        assert_eq!(store.try_list_generations(), Ok(expectation));
        Ok(())
    }

    #[test]
    fn a_link_whose_ordinal_does_not_fit_is_an_error() -> Result<(), Error> {
        let store = try_create_store("ordinal")?;
        let first = store.try_add_generation("/nix/store/a-generation");
        let link_path = store.directory.join("machine-99999999999999999999999-link");
        symlink("/nix/store/b-generation", &link_path)
            .map_err(|source| store.directory_error(&source))?;

        let generations = store.try_list_generations();

        let description = "link machine-99999999999999999999999-link: no ordinal: number too large to fit in target type";
        let expectation = Err(store.directory_error(&description));
        assert_eq!(first, Ok(()));
        assert_eq!(generations, expectation);
        Ok(())
    }

    #[test]
    fn an_older_generation_added_again_becomes_the_newest_with_one_link() -> Result<(), Error> {
        let store = try_create_store("return")?;
        let first = store.try_add_generation("/nix/store/a-generation");
        let second = store.try_add_generation("/nix/store/b-generation");

        let third = store.try_add_generation("/nix/store/a-generation");

        let first_link_path = store.directory.join("machine-1-link");
        let third_link_path = store.directory.join("machine-3-link");
        let profile_path = store.directory.join("machine");
        let third_link =
            fs::read_link(&third_link_path).map_err(|source| store.directory_error(&source))?;
        let profile =
            fs::read_link(&profile_path).map_err(|source| store.directory_error(&source))?;
        let expectation = vec![
            "/nix/store/b-generation".to_owned(),
            "/nix/store/a-generation".to_owned(),
        ];
        assert_eq!(first, Ok(()));
        assert_eq!(second, Ok(()));
        assert_eq!(third, Ok(()));
        assert_eq!(store.try_list_generations(), Ok(expectation));
        assert!(
            !first_link_path.is_symlink(),
            "{}",
            first_link_path.display()
        );
        assert_eq!(third_link, PathBuf::from("/nix/store/a-generation"));
        assert_eq!(profile, PathBuf::from("machine-3-link"));
        Ok(())
    }

    #[test]
    fn a_generation_linked_twice_is_listed_at_its_newest_link_and_a_release_before_it_retains_that_link()
    -> Result<(), Error> {
        let store = try_create_store("copy")?;
        fs::create_dir_all(&store.directory).map_err(|source| store.directory_error(&source))?;
        let links = [
            ("machine-1-link", "/nix/store/a-generation"),
            ("machine-2-link", "/nix/store/b-generation"),
            ("machine-3-link", "/nix/store/a-generation"),
            ("machine-4-link", "/nix/store/c-generation"),
        ];
        for (link_name, target) in links {
            let link_path = store.directory.join(link_name);
            symlink(target, &link_path).map_err(|source| store.directory_error(&source))?;
        }
        let listing = store.try_list_generations();

        let removal = store.try_remove_generation("/nix/store/b-generation");

        let listing_expectation = vec![
            "/nix/store/b-generation".to_owned(),
            "/nix/store/a-generation".to_owned(),
            "/nix/store/c-generation".to_owned(),
        ];
        let expectation = vec![
            "/nix/store/a-generation".to_owned(),
            "/nix/store/c-generation".to_owned(),
        ];
        let following_link_path = store.directory.join("machine-3-link");
        let following_link =
            fs::read_link(&following_link_path).map_err(|source| store.directory_error(&source))?;
        assert_eq!(listing, Ok(listing_expectation));
        assert_eq!(removal, Ok(()));
        assert_eq!(store.try_list_generations(), Ok(expectation));
        assert_eq!(following_link, PathBuf::from("/nix/store/a-generation"));
        Ok(())
    }
}
