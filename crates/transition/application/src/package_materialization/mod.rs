pub(crate) mod parts;
pub mod summary;

use std::collections::BTreeMap;
use std::collections::BTreeSet;

use transition_core_entry::content::Content;
use transition_core_entry::entry::Entry;
use transition_core_entry::entry::parts::EntryParts;
use transition_core_entry::mode::Mode;
use transition_core_entry::presence::Presence;
use transition_core_package::digest::PackageDigest;
use transition_core_package::location::PackageLocation;
use transition_core_package::location::PackageLocationParts;
use transition_core_package::locations::PackageLocations;
use transition_core_package::package::Package;
use transition_core_package::record::PackageRecord;
use transition_core_package::record::PackageRecordParts;
use transition_core_package::rewriting::REWRITING_REVISION;
use transition_core_package::rewriting::ReferenceRewriting;
use transition_core_package::rewriting::ReferenceRewritingParts;
use transition_core_package::rewriting::reader::RewritingReader;
use transition_core_package::rewriting::reader::RewritingReaderParts;
use transition_core_package::source::node::SourceNode;
use transition_core_package::source::node::kind::SourceKind;
use transition_core_package::tree::PackageTree;
use transition_core_package::tree::node::TreeNode;
use transition_core_package::tree::node::TreeNodeParts;
use transition_core_package::tree::node::kind::NodeKind;

use crate::Error;
use crate::activation_occasion::ActivationOccasion;
use crate::composition::Composition;
use crate::error::file_system_error;
use crate::port::activity_log::ActivityLog;
use crate::port::file_system::FileSystem;
use crate::port::file_system::copy_currency::CopyCurrency;
use crate::port::file_system::package_file::PackageFile;
use crate::port::file_system::package_file::PackageFileParts;
use crate::port::hash_function::HashFunction;
use crate::port::package_store::PackageStore;
use parts::PackageMaterializationParts;

const DIRECTORY_MODE: u32 = 0o755;
const PACKAGE_DIRECTORY: &str = "/usr/lib";
const PLACEHOLDER_HASH: [u8; 32] = [0; 32];
const NAME_SEPARATOR: char = '-';
const SEPARATOR: char = '/';

pub(crate) struct PackageMaterialization<'ports, C: Composition> {
    file_system: &'ports C::FileSystem,
    package_store: &'ports C::PackageStore,
    hash_function: &'ports C::HashFunction,
    activity_log: &'ports C::ActivityLog,
    tree_sources: &'ports BTreeSet<String>,
}

impl<'ports, C: Composition> From<PackageMaterializationParts<'ports, C>>
    for PackageMaterialization<'ports, C>
{
    fn from(parts: PackageMaterializationParts<'ports, C>) -> Self {
        let PackageMaterializationParts {
            file_system,
            package_store,
            hash_function,
            activity_log,
            tree_sources,
        } = parts;
        Self {
            file_system,
            package_store,
            hash_function,
            activity_log,
            tree_sources,
        }
    }
}

fn node_path(root: &str, relative_path: &str) -> String {
    if relative_path.is_empty() {
        root.to_owned()
    } else {
        format!("{root}{SEPARATOR}{relative_path}")
    }
}

fn location_error(error: &transition_core_package::Error) -> Error {
    Error::PackageLocation {
        description: format!("package: {error}"),
    }
}

pub(crate) fn relocate_entry(entry: &Entry, locations: &PackageLocations) -> Entry {
    let relocated_path = |path: &str| {
        locations
            .maybe_hierarchy_path(path)
            .or_else(|| {
                locations
                    .maybe_store_path(path)
                    .and_then(|store_path| locations.maybe_hierarchy_path(&store_path))
            })
            .unwrap_or_else(|| path.to_owned())
    };
    let content = match entry.content() {
        Content::Link { target } => Content::Link {
            target: relocated_path(target),
        },
        Content::File {
            source,
            mode,
            capabilities,
        } => Content::File {
            source: relocated_path(source),
            mode: *mode,
            capabilities: *capabilities,
        },
        Content::Mirror { source } => Content::Mirror {
            source: relocated_path(source),
        },
        Content::Directory { mode } => Content::Directory { mode: *mode },
    };
    Entry::from(EntryParts {
        path: entry.path().to_owned(),
        content,
    })
}

pub(crate) fn entry_sources(entries: &[Entry]) -> Vec<String> {
    entries
        .iter()
        .filter_map(|entry| match entry.content() {
            Content::Link { target } => Some(target.clone()),
            Content::File { source, .. } | Content::Mirror { source } => Some(source.clone()),
            Content::Directory { .. } => None,
        })
        .collect()
}

impl<C: Composition> PackageMaterialization<'_, C> {
    pub(crate) fn try_write_packages(
        &self,
        paths: &[String],
        previous_locations: &PackageLocations,
        occasion: ActivationOccasion,
    ) -> Result<PackageLocations, Error> {
        let store_directory = self.package_store.store_directory();
        let package_sources: BTreeSet<String> = paths
            .iter()
            .filter_map(|path| {
                let remainder = path.strip_prefix(store_directory)?;
                let package_name = remainder.split(SEPARATOR).next()?;
                (!package_name.is_empty()).then(|| format!("{store_directory}{package_name}"))
            })
            .collect();
        if package_sources.is_empty() {
            return Ok(PackageLocations::default());
        }
        let source_list: Vec<String> = package_sources.into_iter().collect();
        let closure = self
            .package_store
            .try_read_closure(&source_list)
            .map_err(|error| Error::PackageClosure {
                description: format!("package closure: {error}"),
            })?;
        let mut locations = BTreeMap::new();
        let ordered_packages = closure.ordered_packages();
        let package_total = ordered_packages.len();
        self.activity_log.record(&format!(
            "cymenixos: {package_total} packages in the closure of the generation"
        ));
        let is_previous_revision = previous_locations.revision() == REWRITING_REVISION;
        for (index, package) in ordered_packages.iter().enumerate() {
            let maybe_previous_location = previous_locations
                .maybe_location(package.source())
                .filter(|_| is_previous_revision);
            let location = match maybe_previous_location {
                Some(previous_location) => previous_location.clone(),
                None => self.try_compute_location(package, &locations)?,
            };
            let is_retained_location = match (occasion, maybe_previous_location) {
                (ActivationOccasion::Start, Some(previous_location)) => {
                    self.try_read_location_presence(previous_location)?
                }
                _ => false,
            };
            locations.insert(package.source().to_owned(), location);
            if !is_retained_location {
                self.try_write_package(package, &locations)?;
            }
            if maybe_previous_location.is_none() {
                let position = index + 1;
                let line = format!(
                    "cymenixos: package {position} of {package_total} copied: {}",
                    package.name()
                );
                self.activity_log.record(&line);
            }
        }
        Ok(PackageLocations::from(locations))
    }

    pub(crate) fn try_remove_packages(
        &self,
        previous_locations: &PackageLocations,
        current_locations: &PackageLocations,
    ) -> Result<usize, Error> {
        let current_paths: BTreeSet<String> = current_locations
            .locations()
            .values()
            .map(PackageLocation::path)
            .collect();
        let previous_paths: BTreeSet<String> = previous_locations
            .locations()
            .values()
            .map(PackageLocation::path)
            .collect();
        let mut removals = 0;
        for path in previous_paths.difference(&current_paths) {
            self.file_system
                .try_remove_entry(path)
                .map_err(|error| file_system_error(path, &error))?;
            removals += 1;
        }
        Ok(removals)
    }

    pub(crate) fn try_remove_undeclared_paths(
        &self,
        desired_entries: &[Entry],
        location_paths: &BTreeSet<String>,
    ) -> Result<usize, Error> {
        let presence = self
            .file_system
            .try_read_presence(PACKAGE_DIRECTORY)
            .map_err(|error| file_system_error(PACKAGE_DIRECTORY, &error))?;
        if presence == Presence::Absence {
            return Ok(0);
        }
        let package_prefix = format!("{PACKAGE_DIRECTORY}{SEPARATOR}");
        let entry_paths: BTreeSet<&str> = desired_entries
            .iter()
            .map(Entry::path)
            .filter(|path| path.starts_with(&package_prefix))
            .collect();
        let mut ancestor_paths = BTreeSet::new();
        for entry_path in &entry_paths {
            let mut ancestor = *entry_path;
            while let Some((parent, _)) = ancestor.rsplit_once(SEPARATOR) {
                if parent.len() < PACKAGE_DIRECTORY.len() {
                    break;
                }
                ancestor_paths.insert(parent.to_owned());
                ancestor = parent;
            }
        }
        let mut removals = 0;
        let mut pending_directories = vec![PACKAGE_DIRECTORY.to_owned()];
        while let Some(directory) = pending_directories.pop() {
            let names = self
                .file_system
                .try_read_entry_names(&directory)
                .map_err(|error| file_system_error(&directory, &error))?;
            for name in names {
                let path = node_path(&directory, &name);
                let is_declared =
                    location_paths.contains(&path) || entry_paths.contains(path.as_str());
                if is_declared {
                    continue;
                }
                if ancestor_paths.contains(&path) {
                    pending_directories.push(path);
                    continue;
                }
                self.file_system
                    .try_remove_entry(&path)
                    .map_err(|error| file_system_error(&path, &error))?;
                removals += 1;
            }
        }
        Ok(removals)
    }

    fn try_compute_location(
        &self,
        package: &Package,
        locations: &BTreeMap<String, PackageLocation>,
    ) -> Result<PackageLocation, Error> {
        let placeholder = PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&PLACEHOLDER_HASH),
            name: package.name().to_owned(),
        });
        let mut hashing_locations = locations.clone();
        hashing_locations.insert(package.source().to_owned(), placeholder);
        let rewriting = self.try_compose_rewriting(package, &hashing_locations)?;
        let link_locations = PackageLocations::from(hashing_locations);
        let source_nodes = self.try_read_source_nodes(package.source())?;
        let mut tree_nodes = Vec::with_capacity(source_nodes.len());
        for source_node in source_nodes {
            let source_path = node_path(package.source(), source_node.path());
            let kind = match source_node.kind() {
                SourceKind::Directory => NodeKind::Directory,
                SourceKind::PlainFile => NodeKind::PlainFile {
                    digest: self.try_hash_file(&source_path, &rewriting)?,
                },
                SourceKind::ExecutableFile => NodeKind::ExecutableFile {
                    digest: self.try_hash_file(&source_path, &rewriting)?,
                },
                SourceKind::Link { target } => NodeKind::Link {
                    target: link_target(target, &link_locations),
                },
            };
            tree_nodes.push(TreeNode::from(TreeNodeParts {
                path: source_node.path().to_owned(),
                kind,
            }));
        }
        let tree = PackageTree::from(tree_nodes);
        let tree_bytes = tree.encoded_bytes();
        let tree_hash = self.hash_function.hash(&tree_bytes);
        let record = PackageRecord::from(PackageRecordParts { package, tree_hash });
        let record_bytes = record.encoded_bytes();
        let record_hash = self.hash_function.hash(&record_bytes);
        Ok(PackageLocation::from(PackageLocationParts {
            digest: PackageDigest::from(&record_hash),
            name: package.name().to_owned(),
        }))
    }

    fn try_read_location_presence(&self, location: &PackageLocation) -> Result<bool, Error> {
        let location_path = location.path();
        let presence = self
            .file_system
            .try_read_presence(&location_path)
            .map_err(|error| file_system_error(&location_path, &error))?;
        Ok(presence == Presence::Entry)
    }

    fn try_write_package(
        &self,
        package: &Package,
        locations: &BTreeMap<String, PackageLocation>,
    ) -> Result<(), Error> {
        let Some(location) = locations.get(package.source()) else {
            return Ok(());
        };
        let location_path = location.path();
        let rewriting = self.try_compose_rewriting(package, locations)?;
        let link_locations = PackageLocations::from(locations.clone());
        for source_node in self.try_read_source_nodes(package.source())? {
            let source_path = node_path(package.source(), source_node.path());
            let path = node_path(&location_path, source_node.path());
            match source_node.kind() {
                SourceKind::Directory => {
                    let entry = Entry::from(EntryParts {
                        path,
                        content: Content::Directory {
                            mode: Mode::from(DIRECTORY_MODE),
                        },
                    });
                    self.try_write_entry(&entry)?;
                }
                SourceKind::Link { target } => {
                    let relocated_target = link_target(target, &link_locations);
                    let is_tree = self.tree_sources.contains(package.source());
                    let is_hierarchy_target =
                        relocated_target.starts_with(&format!("{PACKAGE_DIRECTORY}{SEPARATOR}"));
                    if is_tree
                        && is_hierarchy_target
                        && self.try_create_hard_link(&relocated_target, &path)?
                    {
                        continue;
                    }
                    let entry = Entry::from(EntryParts {
                        path,
                        content: Content::Link {
                            target: relocated_target,
                        },
                    });
                    self.try_write_entry(&entry)?;
                }
                SourceKind::PlainFile | SourceKind::ExecutableFile => {
                    self.try_write_file(&source_path, &path, &rewriting)?;
                }
            }
        }
        Ok(())
    }

    fn try_write_file(
        &self,
        source_path: &str,
        path: &str,
        rewriting: &ReferenceRewriting,
    ) -> Result<(), Error> {
        let currency = self
            .file_system
            .try_read_copy_currency(source_path, path)
            .map_err(|error| file_system_error(path, &error))?;
        match currency {
            CopyCurrency::Current => Ok(()),
            CopyCurrency::Stale => {
                let package_file = PackageFile::from(PackageFileParts {
                    path: path.to_owned(),
                    source: source_path.to_owned(),
                    rewriting: rewriting.clone(),
                });
                self.file_system
                    .try_write_package_file(&package_file)
                    .map_err(|error| file_system_error(path, &error))
            }
        }
    }

    fn try_create_hard_link(&self, target: &str, path: &str) -> Result<bool, Error> {
        self.file_system
            .try_create_hard_link(target, path)
            .map_err(|error| file_system_error(path, &error))
    }

    fn try_write_entry(&self, entry: &Entry) -> Result<(), Error> {
        self.file_system
            .try_write_entry(entry)
            .map_err(|error| file_system_error(entry.path(), &error))
    }

    fn try_hash_file(
        &self,
        source_path: &str,
        rewriting: &ReferenceRewriting,
    ) -> Result<[u8; 32], Error> {
        let source = self
            .file_system
            .try_open_source(source_path)
            .map_err(|error| file_system_error(source_path, &error))?;
        let mut reader = RewritingReader::from(RewritingReaderParts { source, rewriting });
        self.hash_function
            .try_hash_reader(&mut reader)
            .map_err(|error| file_system_error(source_path, &error))
    }

    fn try_read_source_nodes(&self, path: &str) -> Result<Vec<SourceNode>, Error> {
        self.file_system
            .try_read_source_nodes(path)
            .map_err(|error| file_system_error(path, &error))
    }

    fn try_compose_rewriting(
        &self,
        package: &Package,
        locations: &BTreeMap<String, PackageLocation>,
    ) -> Result<ReferenceRewriting, Error> {
        let mut replacements = BTreeMap::new();
        let store_directory = self.package_store.store_directory();
        let references = package
            .references()
            .iter()
            .chain(core::iter::once(&package.source().to_owned()))
            .cloned()
            .collect::<BTreeSet<String>>();
        for reference in references {
            if let Some(location) = locations.get(&reference) {
                let padded_path = location
                    .try_padded_path(reference.len())
                    .map_err(|error| location_error(&error))?;
                let (source, target) = hash_replacement(&reference, &padded_path, store_directory);
                replacements.insert(source, target);
            }
        }
        let padding_length = store_directory
            .len()
            .saturating_sub(PACKAGE_DIRECTORY.len());
        Ok(ReferenceRewriting::from(ReferenceRewritingParts {
            store_directory: store_directory.to_owned(),
            hierarchy_directory: format!(
                "{PACKAGE_DIRECTORY}{}",
                SEPARATOR.to_string().repeat(padding_length)
            ),
            replacements,
        }))
    }
}

fn hash_replacement(reference: &str, padded_path: &str, store_directory: &str) -> (String, String) {
    let maybe_prefix_length = reference
        .strip_prefix(store_directory)
        .and_then(|base_name| base_name.find(NAME_SEPARATOR))
        .map(|hash_length| store_directory.len() + hash_length);
    match maybe_prefix_length {
        Some(prefix_length)
            if reference.get(prefix_length..) == padded_path.get(prefix_length..) =>
        {
            (
                reference[..prefix_length].to_owned(),
                padded_path[..prefix_length].to_owned(),
            )
        }
        _ => (reference.to_owned(), padded_path.to_owned()),
    }
}

fn link_target(target: &str, locations: &PackageLocations) -> String {
    locations
        .maybe_hierarchy_path(target)
        .unwrap_or_else(|| target.to_owned())
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_package::package::PackageParts;
    use transition_core_package::source::node::SourceNodeParts;

    use crate::fixture::activity_log::ActivityLogFixture;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::file_system::FileSystemFixture;
    use crate::fixture::hash_function::HashFunctionFixture;
    use crate::fixture::package_store::PackageStoreFixture;

    static TREE_SOURCES: BTreeSet<String> = BTreeSet::new();
    const LIBRARY: &str = "/nix/store/00000000000000000000000000000001-library-1.0";
    const TOOL: &str = "/nix/store/00000000000000000000000000000002-tool-2.0";

    fn package_factory(source: &str, name: &str, references: &[&str]) -> Package {
        Package::from(PackageParts {
            source: source.to_owned(),
            name: name.to_owned(),
            version: String::new(),
            licenses: Vec::new(),
            references: references.iter().copied().map(str::to_owned).collect(),
        })
    }

    fn node_factory(path: &str, kind: SourceKind) -> SourceNode {
        SourceNode::from(SourceNodeParts {
            path: path.to_owned(),
            kind,
        })
    }

    fn package_store_factory() -> PackageStoreFixture {
        let mut package_store = PackageStoreFixture::default();
        package_store.push_package(package_factory(TOOL, "tool-2.0", &[TOOL, LIBRARY]));
        package_store.push_package(package_factory(LIBRARY, "library-1.0", &[]));
        package_store
    }

    fn file_system_factory() -> FileSystemFixture {
        let mut file_system = FileSystemFixture::default();
        file_system.insert_source_nodes(
            LIBRARY,
            vec![
                node_factory("", SourceKind::Directory),
                node_factory("lib", SourceKind::Directory),
                node_factory("lib/library.so", SourceKind::PlainFile),
            ],
        );
        file_system.insert_source_bytes(&format!("{LIBRARY}/lib/library.so"), b"library");
        file_system.insert_source_nodes(
            TOOL,
            vec![
                node_factory("", SourceKind::Directory),
                node_factory("bin", SourceKind::Directory),
                node_factory("bin/tool", SourceKind::ExecutableFile),
                node_factory(
                    "bin/library",
                    SourceKind::Link {
                        target: format!("{LIBRARY}/lib/library.so"),
                    },
                ),
            ],
        );
        let tool_bytes = format!("#!{TOOL}/bin/tool\0{LIBRARY}/lib\0");
        file_system.insert_source_bytes(&format!("{TOOL}/bin/tool"), tool_bytes.as_bytes());
        file_system
    }

    fn materialization_factory<'ports>(
        file_system: &'ports FileSystemFixture,
        package_store: &'ports PackageStoreFixture,
        activity_log: &'ports ActivityLogFixture,
    ) -> PackageMaterialization<'ports, CompositionFixture> {
        PackageMaterialization::from(PackageMaterializationParts {
            file_system,
            package_store,
            hash_function: &HashFunctionFixture,
            activity_log,
            tree_sources: &TREE_SOURCES,
        })
    }

    #[test]
    fn every_reference_of_a_written_file_names_a_location_below_usr_lib_of_the_same_length()
    -> Result<(), Error> {
        let file_system = file_system_factory();
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);
        let paths = vec![format!("{TOOL}/bin/tool")];

        let locations = materialization.try_write_packages(
            &paths,
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;

        let tool_path = locations.maybe_hierarchy_path(TOOL).unwrap_or_default();
        let library_path = locations.maybe_hierarchy_path(LIBRARY).unwrap_or_default();
        let tool_file = file_system
            .package_data(&format!("{tool_path}/bin/tool"))
            .map(|data| String::from_utf8_lossy(&data).into_owned());
        let padded_tool = tool_path.replacen("/usr/lib/", "/usr/lib///", 1);
        let padded_library = library_path.replacen("/usr/lib/", "/usr/lib///", 1);
        assert!(tool_path.starts_with("/usr/lib/"));
        assert_eq!(padded_tool.len(), TOOL.len());
        assert_eq!(
            tool_file,
            Some(format!("#!{padded_tool}/bin/tool\0{padded_library}/lib\0"))
        );
        Ok(())
    }

    #[test]
    fn a_reference_with_a_changed_name_after_its_hash_names_the_location_of_that_hash()
    -> Result<(), Error> {
        let mut file_system = file_system_factory();
        let changed_reference = LIBRARY.replacen("-library-", "-librarary-", 1);
        let tool_bytes = format!("{changed_reference}/share\0");
        file_system.insert_source_bytes(&format!("{TOOL}/bin/tool"), tool_bytes.as_bytes());
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);

        let locations = materialization.try_write_packages(
            &[TOOL.to_owned()],
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;

        let tool_path = locations.maybe_hierarchy_path(TOOL).unwrap_or_default();
        let library_path = locations.maybe_hierarchy_path(LIBRARY).unwrap_or_default();
        let padded_library = library_path.replacen("/usr/lib/", "/usr/lib///", 1);
        let hash_length = LIBRARY.find("-library").unwrap_or_default();
        let tool_file = file_system
            .package_data(&format!("{tool_path}/bin/tool"))
            .map(|data| String::from_utf8_lossy(&data).into_owned());
        assert_eq!(
            tool_file,
            Some(format!(
                "{}-librarary-1.0/share\0",
                &padded_library[..hash_length]
            ))
        );
        Ok(())
    }

    #[test]
    fn a_link_of_a_tree_to_a_file_becomes_a_hard_link_to_that_file_in_the_hierarchy()
    -> Result<(), Error> {
        let file_system = file_system_factory();
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let tree_sources = BTreeSet::from([TOOL.to_owned()]);
        let materialization =
            PackageMaterialization::<CompositionFixture>::from(PackageMaterializationParts {
                file_system: &file_system,
                package_store: &package_store,
                hash_function: &HashFunctionFixture,
                activity_log: &activity_log,
                tree_sources: &tree_sources,
            });

        let locations = materialization.try_write_packages(
            &[TOOL.to_owned()],
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;

        let tool_path = locations.maybe_hierarchy_path(TOOL).unwrap_or_default();
        let library_path = locations.maybe_hierarchy_path(LIBRARY).unwrap_or_default();
        let hard_link = format!("hard link {library_path}/lib/library.so {tool_path}/bin/library");
        assert!(file_system.operations().contains(&hard_link));
        assert!(
            !file_system
                .entries()
                .contains_key(&format!("{tool_path}/bin/library"))
        );
        Ok(())
    }

    #[test]
    fn a_start_reads_no_file_of_a_package_whose_location_exists() -> Result<(), Error> {
        let file_system = file_system_factory();
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);
        let locations = materialization.try_write_packages(
            &[TOOL.to_owned()],
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;
        let start_file_system = FileSystemFixture::default();
        for location in locations.locations().values() {
            start_file_system.insert_entry(Entry::from(EntryParts {
                path: location.path(),
                content: Content::Directory {
                    mode: Mode::from(DIRECTORY_MODE),
                },
            }));
        }
        let start_materialization =
            materialization_factory(&start_file_system, &package_store, &activity_log);

        let start_locations = start_materialization.try_write_packages(
            &[TOOL.to_owned()],
            &locations,
            ActivationOccasion::Start,
        )?;

        assert_eq!(start_locations, locations);
        assert_eq!(start_file_system.package_files(), Vec::new());
        Ok(())
    }

    #[test]
    fn a_start_writes_a_package_whose_location_is_absent_anew() -> Result<(), Error> {
        let file_system = file_system_factory();
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);
        let locations = materialization.try_write_packages(
            &[TOOL.to_owned()],
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;
        let start_file_system = file_system_factory();
        let start_materialization =
            materialization_factory(&start_file_system, &package_store, &activity_log);

        start_materialization.try_write_packages(
            &[TOOL.to_owned()],
            &locations,
            ActivationOccasion::Start,
        )?;

        assert_eq!(
            start_file_system.package_files().len(),
            file_system.package_files().len()
        );
        Ok(())
    }

    #[test]
    fn every_package_written_anew_is_a_line_of_the_activity_log() -> Result<(), Error> {
        let file_system = file_system_factory();
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);
        let locations = materialization.try_write_packages(
            &[TOOL.to_owned()],
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;

        materialization.try_write_packages(
            &[TOOL.to_owned()],
            &locations,
            ActivationOccasion::Switch,
        )?;

        assert_eq!(
            activity_log.lines(),
            [
                "cymenixos: 2 packages in the closure of the generation",
                "cymenixos: package 1 of 2 copied: library-1.0",
                "cymenixos: package 2 of 2 copied: tool-2.0",
                "cymenixos: 2 packages in the closure of the generation",
            ]
        );
        Ok(())
    }

    #[test]
    fn a_link_into_the_store_becomes_a_link_into_the_hierarchy() -> Result<(), Error> {
        let file_system = file_system_factory();
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);
        let paths = vec![TOOL.to_owned()];

        let locations = materialization.try_write_packages(
            &paths,
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;

        let tool_path = locations.maybe_hierarchy_path(TOOL).unwrap_or_default();
        let library_path = locations.maybe_hierarchy_path(LIBRARY).unwrap_or_default();
        let link = file_system
            .entries()
            .get(&format!("{tool_path}/bin/library"))
            .map(|entry| entry.content().clone());
        assert_eq!(
            link,
            Some(Content::Link {
                target: format!("{library_path}/lib/library.so"),
            })
        );
        Ok(())
    }

    #[test]
    fn the_location_of_a_package_follows_its_content() -> Result<(), Error> {
        let file_system = file_system_factory();
        let mut changed_file_system = file_system_factory();
        changed_file_system.insert_source_bytes(&format!("{LIBRARY}/lib/library.so"), b"patched");
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);
        let changed_materialization =
            materialization_factory(&changed_file_system, &package_store, &activity_log);
        let paths = vec![TOOL.to_owned()];

        let locations = materialization.try_write_packages(
            &paths,
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;
        let changed_locations = changed_materialization.try_write_packages(
            &paths,
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;

        assert_ne!(
            locations.maybe_hierarchy_path(LIBRARY),
            changed_locations.maybe_hierarchy_path(LIBRARY)
        );
        assert_ne!(
            locations.maybe_hierarchy_path(TOOL),
            changed_locations.maybe_hierarchy_path(TOOL)
        );
        Ok(())
    }

    #[test]
    fn an_entry_that_reaches_the_store_reaches_the_hierarchy() -> Result<(), Error> {
        let file_system = file_system_factory();
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);
        let paths = vec![TOOL.to_owned()];
        let locations = materialization.try_write_packages(
            &paths,
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;
        let entry = Entry::from(EntryParts {
            path: "/usr/bin/tool".to_owned(),
            content: Content::Link {
                target: format!("{TOOL}/bin/tool"),
            },
        });

        let relocated_entry = relocate_entry(&entry, &locations);

        let tool_path = locations.maybe_hierarchy_path(TOOL).unwrap_or_default();
        assert_eq!(
            relocated_entry.content(),
            &Content::Link {
                target: format!("{tool_path}/bin/tool"),
            }
        );
        Ok(())
    }

    #[test]
    fn a_switch_removes_every_path_of_usr_lib_that_no_entry_and_no_package_declares()
    -> Result<(), Error> {
        let file_system = file_system_factory();
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);
        let locations = materialization.try_write_packages(
            &[TOOL.to_owned()],
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;
        let tool_name = locations
            .maybe_location(TOOL)
            .map(PackageLocation::directory_name)
            .unwrap_or_default();
        file_system.insert_entry(Entry::from(EntryParts {
            path: "/usr/lib".to_owned(),
            content: Content::Directory {
                mode: Mode::from(DIRECTORY_MODE),
            },
        }));
        file_system.insert_entry_names(
            "/usr/lib",
            &[
                tool_name.as_str(),
                "libtool.so.1",
                "gtk-3.0",
                "junk.so",
                "junk",
            ],
        );
        file_system.insert_entry_names("/usr/lib/gtk-3.0", &["modules", "stale"]);
        let declared_entries = [
            Entry::from(EntryParts {
                path: "/usr/lib/libtool.so.1".to_owned(),
                content: Content::Link {
                    target: "/usr/lib/tool/lib/libtool.so.1".to_owned(),
                },
            }),
            Entry::from(EntryParts {
                path: "/usr/lib/gtk-3.0/modules".to_owned(),
                content: Content::Directory {
                    mode: Mode::from(DIRECTORY_MODE),
                },
            }),
        ];

        let location_paths: BTreeSet<String> = locations
            .locations()
            .values()
            .map(PackageLocation::path)
            .collect();

        let removals =
            materialization.try_remove_undeclared_paths(&declared_entries, &location_paths)?;

        let removed_paths: Vec<String> = file_system
            .operations()
            .into_iter()
            .filter_map(|operation| operation.strip_prefix("remove ").map(str::to_owned))
            .collect();
        assert_eq!(removals, 3);
        assert_eq!(
            removed_paths,
            [
                "/usr/lib/junk.so",
                "/usr/lib/junk",
                "/usr/lib/gtk-3.0/stale"
            ]
        );
        Ok(())
    }

    #[test]
    fn a_package_that_left_the_closure_leaves_the_hierarchy() -> Result<(), Error> {
        let file_system = file_system_factory();
        let package_store = package_store_factory();
        let activity_log = ActivityLogFixture::default();
        let materialization = materialization_factory(&file_system, &package_store, &activity_log);
        let library_paths = [LIBRARY.to_owned()];
        let tool_paths = vec![TOOL.to_owned()];
        let previous_locations = materialization.try_write_packages(
            &tool_paths,
            &PackageLocations::default(),
            ActivationOccasion::Switch,
        )?;
        let current_locations = PackageLocations::from(
            previous_locations
                .locations()
                .iter()
                .filter(|(source, _)| library_paths.contains(source))
                .map(|(source, location)| (source.clone(), location.clone()))
                .collect::<BTreeMap<String, PackageLocation>>(),
        );

        let removals =
            materialization.try_remove_packages(&previous_locations, &current_locations)?;

        let tool_path = previous_locations
            .maybe_hierarchy_path(TOOL)
            .unwrap_or_default();
        assert_eq!(removals, 1);
        let removals: Vec<String> = file_system
            .operations()
            .into_iter()
            .filter(|operation| operation.starts_with("remove"))
            .collect();
        assert_eq!(removals, [format!("remove {tool_path}")]);
        Ok(())
    }
}
