mod entry_document;
mod error;
mod location_document;

use std::collections::BTreeMap;
use std::fs;
use std::io::ErrorKind;
use std::io::Write;
use std::path::Path;
use std::path::PathBuf;

use serde::Deserialize;
use serde::Serialize;
use transition_application::account::allocation::Allocation;
use transition_application::current::generation::CurrentGeneration;
use transition_application::entry::Entry;
use transition_application::package::location::PackageLocation;
use transition_application::package::locations::PackageLocations;
use transition_application::package::locations::PackageLocationsParts;
use transition_application::port::state_store;

use entry_document::EntryDocument;
use location_document::LocationDocument;
use location_document::LocationsDocument;

const PACKAGE_DOCUMENT_NAME: &str = "packages.json";
const ORIGINAL_REVISION: u32 = 1;
const GENERATION_FILE_NAME: &str = "current_generation";
const TREE_FILE_NAME: &str = "tree";
pub use error::Error;
use error::parts::ErrorParts;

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
    Error::from(ErrorParts {
        path: path.display().to_string(),
        description: description.to_string(),
    })
}

fn try_read_document_file<T: for<'de> Deserialize<'de> + Default>(path: &Path) -> Result<T, Error> {
    let text = match fs::read_to_string(path) {
        Ok(text) => text,
        Err(source) if source.kind() == ErrorKind::NotFound => return Ok(T::default()),
        Err(source) => return Err(path_error(path, &source)),
    };
    if text.trim().is_empty() {
        return Ok(T::default());
    }
    serde_json::from_str(&text).map_err(|source| path_error(path, &source))
}

impl StateStore {
    fn try_read_document<T: for<'de> Deserialize<'de> + Default>(
        &self,
        name: &str,
    ) -> Result<T, Error> {
        try_read_document_file(&self.state_directory.join(name))
    }

    fn try_write_document<T: Serialize>(&self, name: &str, document: &T) -> Result<(), Error> {
        let path = self.state_directory.join(name);
        let temporary_path = self.state_directory.join(format!("{name}.cymenixos-state"));
        fs::create_dir_all(&self.state_directory)
            .map_err(|source| path_error(&self.state_directory, &source))?;
        let text =
            serde_json::to_string_pretty(document).map_err(|source| path_error(&path, &source))?;
        let bytes = text.as_bytes();
        let mut temporary_file = fs::File::create(&temporary_path)
            .map_err(|source| path_error(&temporary_path, &source))?;
        temporary_file
            .write_all(bytes)
            .map_err(|source| path_error(&temporary_path, &source))?;
        temporary_file
            .sync_all()
            .map_err(|source| path_error(&temporary_path, &source))?;
        match fs::rename(&temporary_path, &path) {
            Ok(()) => {}
            Err(source) if source.kind() == ErrorKind::ResourceBusy => {
                fs::write(&path, bytes).map_err(|source| path_error(&path, &source))?;
                fs::remove_file(&temporary_path)
                    .map_err(|source| path_error(&temporary_path, &source))?;
            }
            Err(source) => return Err(path_error(&path, &source)),
        }
        let directory = fs::File::open(&self.state_directory)
            .map_err(|source| path_error(&self.state_directory, &source))?;
        directory
            .sync_all()
            .map_err(|source| path_error(&self.state_directory, &source))
    }
}

impl state_store::StateStore for StateStore {
    type Error = Error;

    fn try_read_managed_entries(&self) -> Result<Vec<Entry>, Self::Error> {
        let documents: Vec<EntryDocument> = self.try_read_document("configuration.json")?;
        documents.into_iter().map(Entry::try_from).collect()
    }

    fn try_write_managed_entries(&self, entries: &[Entry]) -> Result<(), Self::Error> {
        let documents: Result<Vec<EntryDocument>, Error> =
            entries.iter().map(EntryDocument::try_from).collect();
        self.try_write_document("configuration.json", &documents?)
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
        let path = self.runtime_directory.join(GENERATION_FILE_NAME);
        match fs::read_to_string(&path) {
            Ok(text) => Ok(CurrentGeneration::Presence {
                path: text.trim_end().to_owned(),
            }),
            Err(source) if source.kind() == ErrorKind::NotFound => Ok(CurrentGeneration::Absence),
            Err(source) => Err(path_error(&path, &source)),
        }
    }

    fn try_mark_current_generation(&self, path: &str) -> Result<(), Self::Error> {
        let file_path = self.runtime_directory.join(GENERATION_FILE_NAME);
        let temporary_path = self
            .runtime_directory
            .join(format!("{GENERATION_FILE_NAME}.cymenixos-state"));
        fs::create_dir_all(&self.runtime_directory)
            .map_err(|source| path_error(&self.runtime_directory, &source))?;
        fs::write(&temporary_path, format!("{path}\n"))
            .map_err(|source| path_error(&temporary_path, &source))?;
        fs::rename(&temporary_path, &file_path).map_err(|source| path_error(&file_path, &source))
    }

    fn try_read_mounted_tree(&self) -> Result<Option<String>, Self::Error> {
        let path = self.state_directory.join(TREE_FILE_NAME);
        match fs::read_to_string(&path) {
            Ok(text) => Ok(Some(text.trim_end().to_owned())),
            Err(source) if source.kind() == ErrorKind::NotFound => Ok(None),
            Err(source) => Err(path_error(&path, &source)),
        }
    }

    fn try_read_package_locations(&self) -> Result<PackageLocations, Self::Error> {
        let document: LocationsDocument = self.try_read_document(PACKAGE_DOCUMENT_NAME)?;
        package_locations(document)
    }

    fn try_read_package_locations_below(
        &self,
        root: &str,
    ) -> Result<PackageLocations, Self::Error> {
        let relative_directory = self
            .state_directory
            .strip_prefix("/")
            .unwrap_or(&self.state_directory);
        let path = Path::new(root)
            .join(relative_directory)
            .join(PACKAGE_DOCUMENT_NAME);
        let document: LocationsDocument = try_read_document_file(&path)?;
        package_locations(document)
    }

    fn try_write_package_locations(&self, locations: &PackageLocations) -> Result<(), Self::Error> {
        let documents: BTreeMap<String, LocationDocument> = locations
            .locations()
            .iter()
            .map(|(source, location)| (source.clone(), LocationDocument::from(location)))
            .collect();
        let document = LocationsDocument::Revised {
            revision: locations.revision(),
            locations: documents,
        };
        self.try_write_document(PACKAGE_DOCUMENT_NAME, &document)
    }
}

fn package_locations(document: LocationsDocument) -> Result<PackageLocations, Error> {
    let (revision, documents) = match document {
        LocationsDocument::Revised {
            revision,
            locations,
        } => (revision, locations),
        LocationsDocument::Original(locations) => (ORIGINAL_REVISION, locations),
    };
    let mut locations = BTreeMap::new();
    for (source, location_document) in documents {
        locations.insert(source, PackageLocation::try_from(location_document)?);
    }
    Ok(PackageLocations::from(PackageLocationsParts {
        revision,
        locations,
    }))
}

#[cfg(test)]
mod tests {
    use super::*;
    use state_store::StateStore as _;
    use transition_application::entry::content::Content;
    use transition_application::entry::mode::Mode;
    use transition_application::entry::parts::EntryParts;

    mod fixture {
        use super::*;

        pub fn try_create_store(name: &str) -> Result<StateStore, Error> {
            let process_identifier = std::process::id();
            let directory_name = format!("cymenixos_state_store_{process_identifier}_{name}");
            let temporary_directory = std::env::temp_dir();
            let base = temporary_directory.join(directory_name);
            match fs::remove_dir_all(&base) {
                Ok(()) => {}
                Err(source) if source.kind() == ErrorKind::NotFound => {}
                Err(source) => return Err(path_error(&base, &source)),
            }
            let store = StateStore {
                state_directory: base.join("state"),
                runtime_directory: base.join("run"),
            };
            Ok(store)
        }

        pub fn entry_factory(path: &str, content: Content) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content,
            })
        }
    }

    #[test]
    fn the_tree_that_the_start_mounted_is_the_text_of_its_file_and_absent_without_it()
    -> Result<(), Box<dyn core::error::Error>> {
        let store = fixture::try_create_store("mounted_tree")?;
        let absent_tree = store.try_read_mounted_tree()?;
        fs::create_dir_all(&store.state_directory)?;
        fs::write(
            store.state_directory.join("tree"),
            "/usr/lib/aaaa-desktop\n",
        )?;

        let mounted_tree = store.try_read_mounted_tree()?;

        assert_eq!(absent_tree, None);
        assert_eq!(mounted_tree.as_deref(), Some("/usr/lib/aaaa-desktop"));
        Ok(())
    }

    #[test]
    fn managed_entries_of_every_kind_survive_a_write_and_a_read() -> Result<(), Error> {
        let store = fixture::try_create_store("round_trip")?;
        let entries = vec![
            fixture::entry_factory(
                "/bin",
                Content::Link {
                    target: "usr/bin".to_owned(),
                },
            ),
            fixture::entry_factory(
                "/etc/hostname",
                Content::File {
                    source: "/nix/store/a-hostname".to_owned(),
                    mode: Mode::from(0o644),
                    capabilities: None,
                },
            ),
            fixture::entry_factory(
                "/root",
                Content::Directory {
                    mode: Mode::from(0o700),
                },
            ),
        ];

        let writing = store.try_write_managed_entries(&entries);
        let reading = store.try_read_managed_entries();

        assert_eq!(writing, Ok(()));
        assert_eq!(reading, Ok(entries));
        Ok(())
    }

    #[test]
    fn the_file_of_the_managed_entries_has_the_document_format()
    -> Result<(), Box<dyn core::error::Error>> {
        let store = fixture::try_create_store("format")?;
        let entries = vec![fixture::entry_factory(
            "/root",
            Content::Directory {
                mode: Mode::from(0o700),
            },
        )];

        let writing = store.try_write_managed_entries(&entries);

        let document_path = store.state_directory.join("configuration.json");
        let text = fs::read_to_string(document_path)?;
        let value: serde_json::Value = serde_json::from_str(&text)?;
        let expectation =
            serde_json::json!([{"path": "/root", "kind": "directory", "mode": "0700"}]);
        assert_eq!(writing, Ok(()));
        assert_eq!(value, expectation);
        Ok(())
    }

    #[test]
    fn the_packages_below_a_root_are_the_packages_its_state_directory_records() -> Result<(), Error>
    {
        let rooted_store = fixture::try_create_store("packages_below_root")?;
        let root = rooted_store
            .state_directory
            .parent()
            .map(Path::to_path_buf)
            .unwrap_or_default();
        let root_text = root.display().to_string();
        let writing_store = StateStore {
            state_directory: root.join("var/lib/cymenixos"),
            runtime_directory: root.join("run"),
        };
        let locations = PackageLocations::from(PackageLocationsParts {
            revision: 4,
            locations: BTreeMap::from([(
                "/nix/store/a-tree".to_owned(),
                PackageLocation::from(
                    transition_application::package::location::PackageLocationParts {
                        digest: transition_application::package::digest::PackageDigest::from(
                            &[0_u8; 32],
                        ),
                        name: "desktop".to_owned(),
                    },
                ),
            )]),
        });
        state_store::StateStore::try_write_package_locations(&writing_store, &locations)?;
        let reading_store = StateStore {
            state_directory: PathBuf::from("/var/lib/cymenixos"),
            runtime_directory: PathBuf::from("/run/cymenixos"),
        };

        let read_locations =
            state_store::StateStore::try_read_package_locations_below(&reading_store, &root_text)?;

        assert_eq!(read_locations, locations);
        Ok(())
    }

    #[test]
    fn an_empty_file_of_the_packages_is_a_state_without_packages() -> Result<(), Error> {
        let store = fixture::try_create_store("empty_packages")?;
        let path = store.state_directory.join(PACKAGE_DOCUMENT_NAME);
        fs::create_dir_all(&store.state_directory)
            .map_err(|source| path_error(&store.state_directory, &source))?;
        fs::write(&path, "").map_err(|source| path_error(&path, &source))?;

        let locations = state_store::StateStore::try_read_package_locations(&store)?;

        assert_eq!(locations, PackageLocations::default());
        Ok(())
    }

    #[test]
    fn a_state_without_a_file_has_no_managed_entries() -> Result<(), Error> {
        let store = fixture::try_create_store("empty")?;

        let reading = store.try_read_managed_entries();

        assert_eq!(reading, Ok(Vec::new()));
        Ok(())
    }

    #[test]
    fn a_mirror_is_refused_when_the_entries_are_written() -> Result<(), Error> {
        let store = fixture::try_create_store("mirror")?;
        let entries = vec![fixture::entry_factory(
            "/usr/bin",
            Content::Mirror {
                source: "/nix/store/a-programs/bin".to_owned(),
            },
        )];

        let writing = store.try_write_managed_entries(&entries);

        let expectation = Err(Error::from(ErrorParts {
            path: "/usr/bin".to_owned(),
            description: "mirror not expanded".to_owned(),
        }));
        assert_eq!(writing, expectation);
        Ok(())
    }
}
