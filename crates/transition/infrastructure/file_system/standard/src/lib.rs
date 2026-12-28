mod error;

use std::fs;
use std::io;
use std::io::ErrorKind;
use std::io::Read;
use std::os::unix::fs::MetadataExt as _;
use std::os::unix::fs::PermissionsExt;
use std::os::unix::fs::symlink;
use std::path::Path;

use rustix::fs::Gid;
use rustix::fs::Uid;
use rustix::fs::XattrFlags;
use transition_application::entry::Entry;
use transition_application::entry::capabilities::Capabilities;
use transition_application::entry::content::Content;
use transition_application::entry::operation::Operation;
use transition_application::entry::presence::Presence;
use transition_application::package::rewriting::reader::RewritingReader;
use transition_application::package::rewriting::reader::RewritingReaderParts;
use transition_application::package::source::node::SourceNode;
use transition_application::package::source::node::SourceNodeParts;
use transition_application::package::source::node::kind::SourceKind;
use transition_application::port::file_system;
use transition_application::port::file_system::copy_currency::CopyCurrency;
use transition_application::port::file_system::entry_owner::EntryOwner;
use transition_application::port::file_system::package_file::PackageFile;

pub use error::Error;
use error::parts::ErrorParts;

const DRAFT_MODE: u32 = 0o600;
const TREE_DIRECTORY_MODE: u32 = 0o755;
const TREE_EXECUTABLE_MODE: u32 = 0o755;
const TREE_FILE_MODE: u32 = 0o644;
const HOME_DIRECTORY_MODE: u32 = 0o700;
const OWNER_EXECUTION_BIT: u32 = 0o100;
const PERMISSION_BITS: u32 = 0o7777;
const STORE_DIRECTORY: &str = "/nix/store/";
const CAPABILITY_ATTRIBUTE_NAME: &str = "security.capability";
const CAPABILITY_REVISION_SHIFT: u32 = 24;
const CAPABILITY_REVISION: u32 = 2 << CAPABILITY_REVISION_SHIFT;
const CAPABILITY_EFFECTIVE_FLAG: u32 = 1;
const CAPABILITY_WORD_LENGTH: usize = 4;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct FileSystem;

impl From<()> for FileSystem {
    fn from((): ()) -> Self {
        Self
    }
}

fn path_error(path: &str, source: &std::io::Error) -> Error {
    Error::from(ErrorParts {
        path: path.to_owned(),
        description: source.to_string(),
    })
}

fn try_create_parent(path: &str) -> Result<(), Error> {
    let file_path = Path::new(path);
    match file_path.parent() {
        Some(parent) => fs::create_dir_all(parent).map_err(|source| path_error(path, &source)),
        None => Ok(()),
    }
}

fn try_remove_path(path: &str) -> Result<(), Error> {
    let metadata = match fs::symlink_metadata(path) {
        Ok(metadata) => metadata,
        Err(source) if source.kind() == ErrorKind::NotFound => return Ok(()),
        Err(source) => return Err(path_error(path, &source)),
    };
    let removal = if metadata.is_dir() {
        fs::remove_dir_all(path)
    } else {
        fs::remove_file(path)
    };
    match removal {
        Ok(()) => Ok(()),
        Err(source) if source.kind() == ErrorKind::NotFound => Ok(()),
        Err(source) => Err(path_error(path, &source)),
    }
}

fn removal_error(temporary_path: &str, error: Error) -> Error {
    match try_remove_path(temporary_path) {
        Ok(()) => error,
        Err(removal) => Error::from(ErrorParts {
            path: temporary_path.to_owned(),
            description: format!("removal after {error} failed: {removal}"),
        }),
    }
}

fn excluded_presence(relative_path: &Path, excluded_paths: &[String]) -> bool {
    excluded_paths
        .iter()
        .any(|excluded_path| relative_path.starts_with(excluded_path))
}

fn ancestor_presence(relative_path: &Path, excluded_paths: &[String]) -> bool {
    excluded_paths
        .iter()
        .any(|excluded_path| Path::new(excluded_path).starts_with(relative_path))
}

fn try_read_relative_children(
    root: &Path,
    relative_path: &Path,
) -> Result<Vec<std::path::PathBuf>, Error> {
    let directory = root.join(relative_path);
    let directory_text = directory.display().to_string();
    let reader = fs::read_dir(&directory).map_err(|source| path_error(&directory_text, &source))?;
    let mut children = Vec::new();
    for item in reader {
        let child = item.map_err(|source| path_error(&directory_text, &source))?;
        let file_name = child.file_name();
        children.push(relative_path.join(file_name));
    }
    Ok(children)
}

fn try_clear_directory(target: &Path, excluded_paths: &[String]) -> Result<(), Error> {
    let target_text = target.display().to_string();
    let target_presence = fs::exists(target).map_err(|source| path_error(&target_text, &source))?;
    if !target_presence {
        return Ok(());
    }
    let mut pending_paths = try_read_relative_children(target, Path::new(""))?;
    while let Some(relative_path) = pending_paths.pop() {
        if excluded_presence(&relative_path, excluded_paths) {
            continue;
        }
        let path = target.join(&relative_path);
        let path_text = path.display().to_string();
        let metadata =
            fs::symlink_metadata(&path).map_err(|source| path_error(&path_text, &source))?;
        if metadata.is_dir() && ancestor_presence(&relative_path, excluded_paths) {
            let children = try_read_relative_children(target, &relative_path)?;
            pending_paths.extend(children);
            continue;
        }
        try_remove_path(&path_text)?;
    }
    Ok(())
}

fn try_copy_directory(
    source: &Path,
    target: &Path,
    excluded_paths: &[String],
) -> Result<(), Error> {
    let target_text = target.display().to_string();
    fs::create_dir_all(target).map_err(|error| path_error(&target_text, &error))?;
    let mut pending_paths = try_read_relative_children(source, Path::new(""))?;
    while let Some(relative_path) = pending_paths.pop() {
        if excluded_presence(&relative_path, excluded_paths) {
            continue;
        }
        let source_path = source.join(&relative_path);
        let source_text = source_path.display().to_string();
        let target_path = target.join(&relative_path);
        let target_path_text = target_path.display().to_string();
        let metadata =
            fs::symlink_metadata(&source_path).map_err(|error| path_error(&source_text, &error))?;
        if metadata.is_symlink() {
            let link_target =
                fs::read_link(&source_path).map_err(|error| path_error(&source_text, &error))?;
            symlink(&link_target, &target_path)
                .map_err(|error| path_error(&target_path_text, &error))?;
        } else if metadata.is_dir() {
            fs::create_dir_all(&target_path)
                .map_err(|error| path_error(&target_path_text, &error))?;
            fs::set_permissions(&target_path, metadata.permissions())
                .map_err(|error| path_error(&target_path_text, &error))?;
            let children = try_read_relative_children(source, &relative_path)?;
            pending_paths.extend(children);
        } else {
            fs::copy(&source_path, &target_path)
                .map_err(|error| path_error(&target_path_text, &error))?;
        }
    }
    Ok(())
}

fn try_remove_directory(path: &str) -> Result<(), Error> {
    match fs::symlink_metadata(path) {
        Ok(metadata) if metadata.is_dir() => {
            fs::remove_dir_all(path).map_err(|source| path_error(path, &source))
        }
        Ok(_) => Ok(()),
        Err(source) if source.kind() == ErrorKind::NotFound => Ok(()),
        Err(source) => Err(path_error(path, &source)),
    }
}

fn try_set_mode(path: &Path, mode: u32) -> Result<(), Error> {
    fs::set_permissions(path, fs::Permissions::from_mode(mode)).map_err(|source| {
        let path_text = path.display().to_string();
        path_error(&path_text, &source)
    })
}

fn encode_capabilities(capabilities: &Capabilities) -> Vec<u8> {
    let revision = if capabilities.effective() == 0 {
        CAPABILITY_REVISION
    } else {
        CAPABILITY_REVISION | CAPABILITY_EFFECTIVE_FLAG
    };
    let permitted = capabilities.permitted().to_le_bytes();
    let inheritable = capabilities.inheritable().to_le_bytes();
    let mut attribute = revision.to_le_bytes().to_vec();
    for word_start in [0, CAPABILITY_WORD_LENGTH] {
        attribute.extend(
            permitted
                .iter()
                .skip(word_start)
                .take(CAPABILITY_WORD_LENGTH),
        );
        attribute.extend(
            inheritable
                .iter()
                .skip(word_start)
                .take(CAPABILITY_WORD_LENGTH),
        );
    }
    attribute
}

fn try_set_capabilities(path: &str, capabilities: &Capabilities) -> Result<(), Error> {
    let attribute = encode_capabilities(capabilities);
    let flags = XattrFlags::empty();
    rustix::fs::setxattr(path, CAPABILITY_ATTRIBUTE_NAME, &attribute, flags).map_err(|source| {
        Error::from(ErrorParts {
            path: path.to_owned(),
            description: format!("capabilities {capabilities} not set: {source}"),
        })
    })
}

fn followed_link_metadata(link_path: &Path) -> Option<fs::Metadata> {
    let metadata = fs::metadata(link_path).ok()?;
    let target_path = fs::canonicalize(link_path).ok()?;
    let parent_path = link_path
        .parent()
        .and_then(|parent| fs::canonicalize(parent).ok())?;
    if parent_path.starts_with(&target_path) {
        return None;
    }
    Some(metadata)
}

fn try_copy_current_file(
    source: &Path,
    target: &Path,
    metadata: &fs::Metadata,
) -> Result<(), Error> {
    let target_text = target.display().to_string();
    let source_text = source.display().to_string();
    if entry_copy_currency(&target_text, &source_text, metadata) {
        return Ok(());
    }
    let temporary_path = format!("{target_text}.cymenixos-entry");
    try_remove_path(&temporary_path)?;
    fs::copy(source, &temporary_path).map_err(|error| path_error(&source_text, &error))?;
    try_set_mode(Path::new(&temporary_path), copy_mode(metadata))?;
    let modification = metadata
        .modified()
        .map_err(|error| path_error(&source_text, &error))?;
    fs::File::options()
        .write(true)
        .open(&temporary_path)
        .and_then(|file| file.set_modified(modification))
        .map_err(|error| removal_error(&temporary_path, path_error(&temporary_path, &error)))?;
    try_remove_directory(&target_text)?;
    fs::rename(&temporary_path, target).map_err(|error| path_error(&target_text, &error))
}

fn try_write_tree_directory(target: &Path) -> Result<(), Error> {
    let target_text = target.display().to_string();
    let is_directory = fs::symlink_metadata(target).is_ok_and(|metadata| metadata.is_dir());
    if !is_directory {
        try_remove_path(&target_text)?;
        fs::create_dir(target).map_err(|error| path_error(&target_text, &error))?;
    }
    try_set_mode(target, TREE_DIRECTORY_MODE)
}

fn try_synchronize_tree(source: &Path, target: &Path) -> Result<(), Error> {
    try_write_tree_directory(target)?;
    let mut source_paths = std::collections::BTreeSet::new();
    let mut pending_paths = try_read_relative_children(source, Path::new(""))?;
    while let Some(relative_path) = pending_paths.pop() {
        let source_path = source.join(&relative_path);
        let source_text = source_path.display().to_string();
        let target_path = target.join(&relative_path);
        let target_path_text = target_path.display().to_string();
        source_paths.insert(relative_path.clone());
        let link_metadata =
            fs::symlink_metadata(&source_path).map_err(|error| path_error(&source_text, &error))?;
        let is_hierarchy_link = link_metadata.is_symlink()
            && fs::read_link(&source_path)
                .is_ok_and(|link_target| !link_target.starts_with(STORE_DIRECTORY));
        let followed_metadata = if is_hierarchy_link {
            None
        } else if link_metadata.is_symlink() {
            followed_link_metadata(&source_path)
        } else {
            Some(link_metadata)
        };
        let Some(metadata) = followed_metadata else {
            let link_target =
                fs::read_link(&source_path).map_err(|error| path_error(&source_text, &error))?;
            let is_current =
                fs::read_link(&target_path).is_ok_and(|present| present == link_target);
            if !is_current {
                try_remove_path(&target_path_text)?;
                symlink(&link_target, &target_path)
                    .map_err(|error| path_error(&target_path_text, &error))?;
            }
            continue;
        };
        if metadata.is_dir() {
            try_write_tree_directory(&target_path)?;
            let children = try_read_relative_children(source, &relative_path)?;
            pending_paths.extend(children);
        } else {
            try_copy_current_file(&source_path, &target_path, &metadata)?;
        }
    }
    let mut pending_targets = try_read_relative_children(target, Path::new(""))?;
    while let Some(relative_path) = pending_targets.pop() {
        let target_path = target.join(&relative_path);
        let target_path_text = target_path.display().to_string();
        if !source_paths.contains(&relative_path) {
            try_remove_path(&target_path_text)?;
            continue;
        }
        let is_directory =
            fs::symlink_metadata(&target_path).is_ok_and(|metadata| metadata.is_dir());
        if is_directory {
            pending_targets.extend(try_read_relative_children(target, &relative_path)?);
        }
    }
    Ok(())
}

fn try_transfer_directory(path: &Path, user: Uid, group: Gid) -> Result<(), Error> {
    let path_text = path.display().to_string();
    match fs::symlink_metadata(path) {
        Ok(metadata) if metadata.is_dir() && metadata.uid() == 0 => {}
        Ok(_) => return Ok(()),
        Err(error) if error.kind() == ErrorKind::NotFound => {
            fs::create_dir_all(path).map_err(|source| path_error(&path_text, &source))?;
            try_set_mode(path, HOME_DIRECTORY_MODE)?;
        }
        Err(error) => return Err(path_error(&path_text, &error)),
    }
    let directory = rustix::fs::open(
        path,
        rustix::fs::OFlags::RDONLY | rustix::fs::OFlags::DIRECTORY | rustix::fs::OFlags::NOFOLLOW,
        rustix::fs::Mode::empty(),
    )
    .map_err(|source| path_error(&path_text, &std::io::Error::from(source)))?;
    rustix::fs::fchown(&directory, Some(user), Some(group))
        .map_err(|source| path_error(&path_text, &std::io::Error::from(source)))
}

fn try_transfer_ancestors(home: &str, path: &str, user: Uid, group: Gid) -> Result<(), Error> {
    let Some(relative_path) = path.strip_prefix(home) else {
        return Ok(());
    };
    let mut ancestor = std::path::PathBuf::from(home);
    let components: Vec<&str> = relative_path
        .split('/')
        .filter(|part| !part.is_empty())
        .collect();
    for component in components.iter().take(components.len().saturating_sub(1)) {
        ancestor.push(component);
        let is_directory = fs::symlink_metadata(&ancestor).is_ok_and(|metadata| metadata.is_dir());
        if !is_directory {
            return Ok(());
        }
        try_transfer_directory(&ancestor, user, group)?;
    }
    Ok(())
}

fn try_assume_owner(home: &str, user: Uid, group: Gid) -> Result<(), Error> {
    let identity_error =
        |source: rustix::io::Errno| path_error(home, &std::io::Error::from(source));
    rustix::thread::set_thread_groups(&[group]).map_err(identity_error)?;
    rustix::thread::set_thread_res_gid(group, group, group).map_err(identity_error)?;
    rustix::thread::set_thread_res_uid(user, user, user).map_err(identity_error)
}

fn copy_mode(metadata: &fs::Metadata) -> u32 {
    if metadata.permissions().mode() & OWNER_EXECUTION_BIT == 0 {
        TREE_FILE_MODE
    } else {
        TREE_EXECUTABLE_MODE
    }
}

fn try_read_source_kind(path: &Path) -> Result<SourceKind, Error> {
    let path_text = path.display().to_string();
    let metadata = fs::symlink_metadata(path).map_err(|source| path_error(&path_text, &source))?;
    if metadata.file_type().is_symlink() {
        let target = fs::read_link(path).map_err(|source| path_error(&path_text, &source))?;
        let target_text = target.into_os_string().into_string().map_err(|raw| {
            Error::from(ErrorParts {
                path: path_text.clone(),
                description: format!("link target {} not UTF-8", raw.display()),
            })
        })?;
        return Ok(SourceKind::Link {
            target: target_text,
        });
    }
    if metadata.is_dir() {
        return Ok(SourceKind::Directory);
    }
    if metadata.permissions().mode() & OWNER_EXECUTION_BIT == 0 {
        Ok(SourceKind::PlainFile)
    } else {
        Ok(SourceKind::ExecutableFile)
    }
}

fn try_read_relative_text(relative_path: &Path) -> Result<String, Error> {
    relative_path.to_str().map(str::to_owned).ok_or_else(|| {
        Error::from(ErrorParts {
            path: relative_path.display().to_string(),
            description: "name not UTF-8".to_owned(),
        })
    })
}

fn entry_copy_currency(path: &str, source: &str, source_metadata: &fs::Metadata) -> bool {
    copy_currency(path, source_metadata)
        && fs::read(path).is_ok_and(|present_bytes| fs::read(source).ok() == Some(present_bytes))
}

fn copy_currency(path: &str, source_metadata: &fs::Metadata) -> bool {
    let Ok(present_metadata) = fs::symlink_metadata(path) else {
        return false;
    };
    present_metadata.is_file()
        && present_metadata.len() == source_metadata.len()
        && present_metadata.permissions().mode() & PERMISSION_BITS == copy_mode(source_metadata)
        && present_metadata.modified().ok() == source_metadata.modified().ok()
}

impl FileSystem {
    fn try_create_link(path: &str, target: &str) -> Result<(), Error> {
        if target.starts_with(STORE_DIRECTORY) {
            return Self::try_write_copy(path, target);
        }
        let temporary_path = format!("{path}.cymenixos-entry");
        try_remove_path(&temporary_path)?;
        symlink(target, &temporary_path).map_err(|source| path_error(&temporary_path, &source))?;
        try_remove_directory(path)?;
        fs::rename(&temporary_path, path).map_err(|source| path_error(path, &source))
    }

    fn try_write_copy(path: &str, source: &str) -> Result<(), Error> {
        let metadata = fs::metadata(source).map_err(|error| path_error(source, &error))?;
        let temporary_path = format!("{path}.cymenixos-entry");
        try_remove_path(&temporary_path)?;
        if metadata.is_dir() {
            return Self::try_write_tree(path, source, &temporary_path);
        }
        if entry_copy_currency(path, source, &metadata) {
            return Ok(());
        }
        fs::copy(source, &temporary_path).map_err(|error| path_error(source, &error))?;
        let mode = copy_mode(&metadata);
        try_set_mode(Path::new(&temporary_path), mode)?;
        let modification = metadata
            .modified()
            .map_err(|error| path_error(source, &error))?;
        fs::File::options()
            .write(true)
            .open(&temporary_path)
            .and_then(|file| file.set_modified(modification))
            .map_err(|error| removal_error(&temporary_path, path_error(&temporary_path, &error)))?;
        try_remove_directory(path)?;
        fs::rename(&temporary_path, path).map_err(|error| path_error(path, &error))
    }

    fn try_write_file(
        path: &str,
        source: &str,
        mode: u32,
        maybe_capabilities: Option<&Capabilities>,
    ) -> Result<(), Error> {
        let temporary_path = format!("{path}.cymenixos-entry");
        try_remove_path(&temporary_path)?;
        let metadata = fs::metadata(source).map_err(|error| path_error(source, &error))?;
        if metadata.is_dir() {
            if let Some(capabilities) = maybe_capabilities {
                return Err(Error::from(ErrorParts {
                    path: path.to_owned(),
                    description: format!("capabilities {capabilities} on directory {source}"),
                }));
            }
            return Self::try_write_tree(path, source, &temporary_path);
        }
        let is_current = maybe_capabilities.is_none()
            && fs::symlink_metadata(path).is_ok_and(|present| {
                present.is_file()
                    && present.len() == metadata.len()
                    && present.permissions().mode() & PERMISSION_BITS == mode
                    && present.modified().ok() == metadata.modified().ok()
            })
            && fs::read(path)
                .is_ok_and(|present_bytes| fs::read(source).ok() == Some(present_bytes));
        if is_current {
            return Ok(());
        }
        fs::copy(source, &temporary_path).map_err(|error| path_error(source, &error))?;
        try_set_mode(Path::new(&temporary_path), DRAFT_MODE)
            .map_err(|error| removal_error(&temporary_path, error))?;
        let modification = metadata
            .modified()
            .map_err(|error| path_error(source, &error))?;
        fs::File::options()
            .write(true)
            .open(&temporary_path)
            .and_then(|file| file.set_modified(modification))
            .map_err(|error| removal_error(&temporary_path, path_error(&temporary_path, &error)))?;
        let installation = Self::try_install_file(path, &temporary_path, mode, maybe_capabilities);
        installation.map_err(|error| removal_error(&temporary_path, error))
    }

    fn try_install_file(
        path: &str,
        temporary_path: &str,
        mode: u32,
        maybe_capabilities: Option<&Capabilities>,
    ) -> Result<(), Error> {
        if let Some(capabilities) = maybe_capabilities {
            try_set_capabilities(temporary_path, capabilities)?;
        }
        try_set_mode(Path::new(temporary_path), mode)?;
        try_remove_directory(path)?;
        fs::rename(temporary_path, path).map_err(|error| path_error(path, &error))
    }

    fn try_write_tree(path: &str, source: &str, temporary_path: &str) -> Result<(), Error> {
        try_remove_path(temporary_path)?;
        try_synchronize_tree(Path::new(source), Path::new(path))
    }

    fn try_prepare_directory(path: &str, mode: u32) -> Result<(), Error> {
        let directory_presence = match fs::symlink_metadata(path) {
            Ok(metadata) => metadata.is_dir(),
            Err(source) if source.kind() == ErrorKind::NotFound => false,
            Err(source) => return Err(path_error(path, &source)),
        };
        if !directory_presence {
            try_remove_path(path)?;
            fs::create_dir_all(path).map_err(|source| path_error(path, &source))?;
        }
        try_set_mode(Path::new(path), mode)
    }
}

impl file_system::FileSystem for FileSystem {
    type Error = Error;

    fn try_read_source_nodes(&self, path: &str) -> Result<Vec<SourceNode>, Self::Error> {
        let root = Path::new(path);
        let mut nodes = Vec::new();
        let mut pending_paths = vec![std::path::PathBuf::new()];
        while let Some(relative_path) = pending_paths.pop() {
            let node_path = if relative_path.as_os_str().is_empty() {
                root.to_path_buf()
            } else {
                root.join(&relative_path)
            };
            let kind = try_read_source_kind(&node_path)?;
            if kind == SourceKind::Directory {
                pending_paths.extend(try_read_relative_children(root, &relative_path)?);
            }
            nodes.push(SourceNode::from(SourceNodeParts {
                path: try_read_relative_text(&relative_path)?,
                kind,
            }));
        }
        nodes.sort();
        Ok(nodes)
    }

    fn try_open_source(&self, path: &str) -> Result<Box<dyn Read + '_>, Self::Error> {
        let file = fs::File::open(path).map_err(|source| path_error(path, &source))?;
        Ok(Box::new(file))
    }

    fn try_read_copy_currency(
        &self,
        source: &str,
        path: &str,
    ) -> Result<CopyCurrency, Self::Error> {
        let metadata = fs::metadata(source).map_err(|error| path_error(source, &error))?;
        Ok(if copy_currency(path, &metadata) {
            CopyCurrency::Current
        } else {
            CopyCurrency::Stale
        })
    }

    fn try_write_package_file(&self, package_file: &PackageFile) -> Result<(), Self::Error> {
        let path = package_file.path();
        let source = package_file.source();
        let metadata = fs::metadata(source).map_err(|error| path_error(source, &error))?;
        let temporary_path = format!("{path}.cymenixos-entry");
        try_create_parent(path)?;
        try_remove_path(&temporary_path)?;
        let source_file = fs::File::open(source).map_err(|error| path_error(source, &error))?;
        let mut reader = RewritingReader::from(RewritingReaderParts {
            source: source_file,
            rewriting: package_file.rewriting(),
        });
        let mut temporary_file = fs::File::create(&temporary_path)
            .map_err(|error| path_error(&temporary_path, &error))?;
        io::copy(&mut reader, &mut temporary_file)
            .map_err(|error| removal_error(&temporary_path, path_error(&temporary_path, &error)))?;
        drop(temporary_file);
        let mode = copy_mode(&metadata);
        try_set_mode(Path::new(&temporary_path), mode)?;
        let modification = metadata
            .modified()
            .map_err(|error| path_error(source, &error))?;
        fs::File::options()
            .write(true)
            .open(&temporary_path)
            .and_then(|file| file.set_modified(modification))
            .map_err(|error| removal_error(&temporary_path, path_error(&temporary_path, &error)))?;
        try_remove_directory(path)?;
        fs::rename(&temporary_path, path).map_err(|error| path_error(path, &error))
    }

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
        if target.starts_with(STORE_DIRECTORY) {
            return Ok(Presence::Entry);
        }
        Ok(Presence::Link { target })
    }

    fn try_read_canonical_path(&self, path: &str) -> Result<Option<String>, Self::Error> {
        match fs::canonicalize(path) {
            Ok(canonical) => Ok(Some(canonical.display().to_string())),
            Err(source) if source.kind() == ErrorKind::NotFound => Ok(None),
            Err(source) => Err(path_error(path, &source)),
        }
    }

    fn try_write_entry(&self, entry: &Entry) -> Result<(), Self::Error> {
        let path = entry.path();
        try_create_parent(path)?;
        match entry.content() {
            Content::Link { target } => Self::try_create_link(path, target),
            Content::File {
                source,
                mode,
                capabilities,
            } => Self::try_write_file(path, source, mode.value(), capabilities.as_ref()),
            Content::Directory { mode } => Self::try_prepare_directory(path, mode.value()),
            Content::Mirror { .. } => Err(Error::from(ErrorParts {
                path: path.to_owned(),
                description: "mirror not expanded".to_owned(),
            })),
        }
    }

    fn try_remove_entry(&self, path: &str) -> Result<(), Self::Error> {
        try_remove_path(path)
    }

    fn try_create_hard_link(&self, target: &str, path: &str) -> Result<bool, Self::Error> {
        let Ok(canonical_target) = fs::canonicalize(target) else {
            return Ok(false);
        };
        let is_file = fs::metadata(&canonical_target).is_ok_and(|metadata| metadata.is_file());
        if !is_file {
            return Ok(false);
        }
        try_create_parent(path)?;
        try_remove_path(path)?;
        match fs::hard_link(&canonical_target, path) {
            Ok(()) => Ok(true),
            Err(error) if error.kind() == ErrorKind::CrossesDevices => Ok(false),
            Err(error) => Err(path_error(path, &error)),
        }
    }

    fn try_conduct_owned_operations(
        &self,
        owner: &EntryOwner,
        operations: &[Operation],
    ) -> Result<(), Self::Error> {
        let user = Uid::from_raw(owner.user_identifier());
        let group = Gid::from_raw(owner.group_identifier());
        let home = owner.home();
        try_transfer_directory(Path::new(home), user, group)?;
        for operation in operations {
            let path = match operation {
                Operation::Creation { entry } => entry.path(),
                Operation::Removal { path } => path.as_str(),
            };
            try_transfer_ancestors(home, path, user, group)?;
            if let Operation::Creation { entry } = operation
                && let Content::Directory { .. } = entry.content()
                && fs::symlink_metadata(path).is_ok_and(|metadata| metadata.is_dir())
            {
                try_transfer_directory(Path::new(path), user, group)?;
            }
        }
        std::thread::scope(|scope| {
            let worker = scope.spawn(|| -> Result<(), Error> {
                try_assume_owner(home, user, group)?;
                for operation in operations {
                    match operation {
                        Operation::Creation { entry } => self.try_write_entry(entry)?,
                        Operation::Removal { path } => try_remove_path(path)?,
                    }
                }
                Ok(())
            });
            worker.join().unwrap_or_else(|_| {
                Err(Error::from(ErrorParts {
                    path: home.to_owned(),
                    description: "the worker of the owner ended without a result".to_owned(),
                }))
            })
        })
    }

    fn try_read_entry_names(&self, directory: &str) -> Result<Vec<String>, Self::Error> {
        let reader = fs::read_dir(directory).map_err(|source| path_error(directory, &source))?;
        let mut names = Vec::new();
        for item in reader {
            let item = item.map_err(|source| path_error(directory, &source))?;
            let name = item.file_name().into_string().map_err(|raw| {
                Error::from(ErrorParts {
                    path: directory.to_owned(),
                    description: format!("name {} not UTF-8", raw.display()),
                })
            })?;
            names.push(name);
        }
        names.sort();
        Ok(names)
    }

    fn try_read_text(&self, path: &str) -> Result<String, Self::Error> {
        fs::read_to_string(path).map_err(|source| path_error(path, &source))
    }

    fn try_copy_file(&self, source: &str, target: &str) -> Result<(), Self::Error> {
        let target_presence = fs::exists(target).map_err(|source| path_error(target, &source))?;
        if target_presence {
            return Ok(());
        }
        let temporary_path = format!("{target}.cymenixos-copy");
        try_create_parent(target)?;
        fs::copy(source, &temporary_path).map_err(|error| path_error(source, &error))?;
        fs::rename(&temporary_path, target).map_err(|error| path_error(target, &error))
    }

    fn try_mirror_directory(
        &self,
        source: &str,
        target: &str,
        excluded_paths: &[String],
    ) -> Result<(), Self::Error> {
        let source_path = Path::new(source);
        let target_path = Path::new(target);
        try_clear_directory(target_path, excluded_paths)?;
        let source_presence =
            fs::exists(source_path).map_err(|error| path_error(source, &error))?;
        if !source_presence {
            return Ok(());
        }
        try_copy_directory(source_path, target_path, excluded_paths)
    }

    fn try_write_text(&self, path: &str, text: &str) -> Result<(), Self::Error> {
        let temporary_path = format!("{path}.cymenixos-text");
        try_create_parent(path)?;
        fs::write(&temporary_path, text).map_err(|source| path_error(&temporary_path, &source))?;
        match fs::rename(&temporary_path, path) {
            Ok(()) => Ok(()),
            Err(source) if source.kind() == ErrorKind::ResourceBusy => {
                try_remove_path(&temporary_path)?;
                fs::write(path, text).map_err(|source| path_error(path, &source))
            }
            Err(source) => Err(path_error(path, &source)),
        }
    }

    fn try_read_size(&self, path: &str) -> Result<u64, Self::Error> {
        fs::metadata(path)
            .map(|metadata| metadata.len())
            .map_err(|source| path_error(path, &source))
    }

    fn try_read_available_bytes(&self, path: &str) -> Result<u64, Self::Error> {
        let statistics = rustix::fs::statvfs(path).map_err(|source| {
            let error = std::io::Error::from(source);
            path_error(path, &error)
        })?;
        Ok(statistics.f_bavail.saturating_mul(statistics.f_frsize))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use file_system::FileSystem as _;
    use std::ffi::OsStr;
    use std::os::unix::ffi::OsStrExt;
    use transition_application::entry::mode::Mode;
    use transition_application::entry::parts::EntryParts;
    use transition_application::package::rewriting::ReferenceRewriting;
    use transition_application::package::rewriting::ReferenceRewritingParts;
    use transition_application::port::file_system::package_file::PackageFileParts;

    fn rewriting_factory() -> ReferenceRewriting {
        ReferenceRewriting::from(ReferenceRewritingParts {
            store_directory: "/nix/store/".to_owned(),
            hierarchy_directory: "/usr/lib///".to_owned(),
            replacements: std::collections::BTreeMap::from([(
                "/nix/store/a".to_owned(),
                "/usr/lib///a".to_owned(),
            )]),
        })
    }

    mod fixture {
        use super::*;

        pub fn try_create_root(name: &str) -> Result<String, Error> {
            let process_identifier = std::process::id();
            let directory_name =
                format!("cymenixos_file_system_standard_{process_identifier}_{name}");
            let temporary_directory = std::env::temp_dir();
            let root = temporary_directory.join(directory_name);
            let root_text = root.display().to_string();
            try_remove_path(&root_text)?;
            fs::create_dir_all(&root).map_err(|source| path_error(&root_text, &source))?;
            Ok(root_text)
        }

        pub fn try_create_text(path: &str, text: &str) -> Result<(), Error> {
            try_create_parent(path)?;
            fs::write(path, text).map_err(|source| path_error(path, &source))
        }

        pub fn try_read_mode(path: &str) -> Result<u32, Error> {
            let metadata = fs::metadata(path).map_err(|source| path_error(path, &source))?;
            let mode = metadata.permissions().mode() & 0o7777;
            Ok(mode)
        }

        pub fn link_factory(path: &str, target: &str) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::Link {
                    target: target.to_owned(),
                },
            })
        }

        pub fn file_factory(path: &str, source: &str, mode: u32) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::File {
                    source: source.to_owned(),
                    mode: Mode::from(mode),
                    capabilities: None,
                },
            })
        }

        pub fn directory_factory(path: &str, mode: u32) -> Entry {
            Entry::from(EntryParts {
                path: path.to_owned(),
                content: Content::Directory {
                    mode: Mode::from(mode),
                },
            })
        }
    }

    #[test]
    fn a_link_is_written_with_its_parents_and_a_relative_target()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("link_absent")?;
        let path = format!("{root}/etc/deep/bin");
        let entry = fixture::link_factory(&path, "usr/bin");

        let outcome = FileSystem.try_write_entry(&entry);

        let presence = FileSystem.try_read_presence(&path);
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            presence,
            Ok(Presence::Link {
                target: "usr/bin".to_owned()
            })
        );
        Ok(())
    }

    #[test]
    fn a_copy_is_a_writable_file_that_the_next_creation_brings_back_to_its_source()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("store_link_copy")?;
        let source = format!("{root}/source/program");
        let path = format!("{root}/usr/bin/program");
        fixture::try_create_text(&source, "declared")?;
        fs::set_permissions(&source, fs::Permissions::from_mode(0o555))?;

        try_create_parent(&path)?;
        FileSystem::try_write_copy(&path, &source)?;
        let first_mode = fixture::try_read_mode(&path)?;
        fs::write(&path, "edited by the owner")?;
        let edited = fs::read_to_string(&path)?;
        FileSystem::try_write_copy(&path, &source)?;
        let restored = fs::read_to_string(&path)?;
        let link_presence = fs::symlink_metadata(&path)?.file_type().is_symlink();

        assert_eq!(first_mode, 0o755);
        assert_eq!(edited, "edited by the owner");
        assert_eq!(restored, "declared");
        assert!(!link_presence);
        Ok(())
    }

    #[test]
    fn an_untouched_copy_is_not_written_again() -> Result<(), Box<dyn core::error::Error>> {
        use std::os::unix::fs::MetadataExt as _;
        let root = fixture::try_create_root("store_link_untouched")?;
        let source = format!("{root}/source/settings");
        let path = format!("{root}/etc/settings");
        fixture::try_create_text(&source, "declared")?;

        try_create_parent(&path)?;
        FileSystem::try_write_copy(&path, &source)?;
        let first_inode = fs::metadata(&path)?.ino();
        FileSystem::try_write_copy(&path, &source)?;
        let second_inode = fs::metadata(&path)?.ino();

        assert_eq!(first_inode, second_inode);
        Ok(())
    }

    #[test]
    fn a_copy_of_a_directory_is_a_tree_of_writable_files() -> Result<(), Box<dyn core::error::Error>>
    {
        let root = fixture::try_create_root("store_link_tree")?;
        let source = format!("{root}/source/xdg");
        let path = format!("{root}/etc/xdg");
        fixture::try_create_text(&format!("{source}/autostart/entry.desktop"), "entry")?;

        try_create_parent(&path)?;
        FileSystem::try_write_copy(&path, &source)?;
        let text = fs::read_to_string(format!("{path}/autostart/entry.desktop"))?;
        let link_presence = fs::symlink_metadata(&path)?.file_type().is_symlink();

        assert_eq!(text, "entry");
        assert!(!link_presence);
        Ok(())
    }

    #[test]
    fn a_link_replaces_another_link() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("link_replacing_link")?;
        let path = format!("{root}/bin");
        symlink("old", &path)?;
        let entry = fixture::link_factory(&path, "new");

        let outcome = FileSystem.try_write_entry(&entry);

        let presence = FileSystem.try_read_presence(&path);
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            presence,
            Ok(Presence::Link {
                target: "new".to_owned()
            })
        );
        Ok(())
    }

    #[test]
    fn a_link_replaces_a_file() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("link_replacing_file")?;
        let path = format!("{root}/hostname");
        fixture::try_create_text(&path, "edited")?;
        let entry = fixture::link_factory(&path, "target");

        let outcome = FileSystem.try_write_entry(&entry);

        let presence = FileSystem.try_read_presence(&path);
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            presence,
            Ok(Presence::Link {
                target: "target".to_owned()
            })
        );
        Ok(())
    }

    #[test]
    fn a_link_replaces_a_real_directory_with_its_tree() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("link_replacing_directory")?;
        let path = format!("{root}/bin");
        let inner_path = format!("{path}/inner/file");
        fixture::try_create_text(&inner_path, "content")?;
        let entry = fixture::link_factory(&path, "usr/bin");

        let outcome = FileSystem.try_write_entry(&entry);

        let presence = FileSystem.try_read_presence(&path);
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            presence,
            Ok(Presence::Link {
                target: "usr/bin".to_owned()
            })
        );
        Ok(())
    }

    #[test]
    fn a_file_is_a_real_copy_with_its_mode() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("file_copy")?;
        let source = format!("{root}/store/helper");
        fixture::try_create_text(&source, "binary")?;
        let path = format!("{root}/usr/bin/helper");
        let entry = fixture::file_factory(&path, &source, 0o750);

        let outcome = FileSystem.try_write_entry(&entry);

        let presence = FileSystem.try_read_presence(&path);
        assert_eq!(outcome, Ok(()));
        assert_eq!(presence, Ok(Presence::Entry));
        assert_eq!(fs::read_to_string(&path)?, "binary");
        assert_eq!(fixture::try_read_mode(&path)?, 0o750);
        Ok(())
    }

    #[test]
    fn a_file_replaces_a_link_without_touching_its_target()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("file_replacing_link")?;
        let source = format!("{root}/store/hostname");
        fixture::try_create_text(&source, "new")?;
        let path = format!("{root}/etc/hostname");
        try_create_parent(&path)?;
        symlink(&source, &path)?;
        let entry = fixture::file_factory(&path, &source, 0o644);

        let outcome = FileSystem.try_write_entry(&entry);

        let presence = FileSystem.try_read_presence(&path);
        assert_eq!(outcome, Ok(()));
        assert_eq!(presence, Ok(Presence::Entry));
        assert_eq!(fs::read_to_string(&source)?, "new");
        assert_eq!(fs::read_to_string(&path)?, "new");
        Ok(())
    }

    #[test]
    fn a_file_replaces_a_file_that_an_account_edited() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("file_replacing_file")?;
        let source = format!("{root}/store/hostname");
        fixture::try_create_text(&source, "generated")?;
        let path = format!("{root}/etc/hostname");
        fixture::try_create_text(&path, "edited")?;
        let entry = fixture::file_factory(&path, &source, 0o644);

        let outcome = FileSystem.try_write_entry(&entry);

        assert_eq!(outcome, Ok(()));
        assert_eq!(fs::read_to_string(&path)?, "generated");
        Ok(())
    }

    #[test]
    fn a_file_whose_source_changed_its_bytes_but_not_its_size_or_time_is_copied_again()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("file_with_changed_bytes")?;
        let source = format!("{root}/usr/lib/configuration/system.conf");
        fixture::try_create_text(&source, "/usr/lib///aaaa-polkit")?;
        let path = format!("{root}/etc/system.conf");
        let entry = fixture::file_factory(&path, &source, 0o644);
        FileSystem.try_write_entry(&entry)?;
        let modification = fs::metadata(&source)?.modified()?;
        fs::write(&source, "/usr/lib///bbbb-polkit")?;
        fs::File::options()
            .write(true)
            .open(&source)?
            .set_modified(modification)?;

        let outcome = FileSystem.try_write_entry(&entry);

        assert_eq!(outcome, Ok(()));
        assert_eq!(fs::read_to_string(&path)?, "/usr/lib///bbbb-polkit");
        Ok(())
    }

    #[test]
    fn a_file_is_written_beside_its_path_and_renamed_over_it()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("renamed_file")?;
        let source = format!("{root}/store/kitty.conf");
        fixture::try_create_text(&source, "generated")?;
        let path = format!("{root}/home/alice/.config/kitty/kitty.conf");
        fixture::try_create_text(&path, "edited")?;
        let previous_file = fs::File::open(&path)?;
        let entry = fixture::file_factory(&path, &source, 0o644);

        let outcome = FileSystem.try_write_entry(&entry);

        let previous_text = std::io::read_to_string(previous_file)?;
        let temporary_path = format!("{path}.cymenixos-entry");
        let temporary_presence = fs::exists(&temporary_path)?;
        assert_eq!(outcome, Ok(()));
        assert_eq!(fs::read_to_string(&path)?, "generated");
        assert_eq!(previous_text, "edited");
        assert!(!temporary_presence);
        Ok(())
    }

    #[test]
    fn a_file_whose_source_is_a_directory_is_copied_as_a_tree()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("tree")?;
        let source = format!("{root}/store/stage");
        let text_source = format!("{source}/text");
        let script_source = format!("{source}/nested/run");
        let alias_source = format!("{source}/alias");
        fixture::try_create_text(&text_source, "plain")?;
        fixture::try_create_text(&script_source, "script")?;
        let script_permissions = fs::Permissions::from_mode(0o500);
        fs::set_permissions(&script_source, script_permissions)?;
        symlink(&text_source, &alias_source)?;
        let path = format!("{root}/etc/stage");
        let stale_path = format!("{path}/stale");
        fixture::try_create_text(&stale_path, "stale")?;
        let entry = fixture::file_factory(&path, &source, 0o600);

        let outcome = FileSystem.try_write_entry(&entry);

        let alias_path = format!("{path}/alias");
        let alias_presence = FileSystem.try_read_presence(&alias_path);
        let previous_path = format!("{path}.cymenixos-previous");
        let temporary_path = format!("{path}.cymenixos-entry");
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            alias_presence,
            Ok(Presence::Link {
                target: text_source.clone()
            })
        );
        assert_eq!(fs::read_to_string(&alias_path)?, "plain");
        assert_eq!(fixture::try_read_mode(&format!("{path}/text"))?, 0o644);
        assert_eq!(
            fixture::try_read_mode(&format!("{path}/nested/run"))?,
            0o755
        );
        assert_eq!(fixture::try_read_mode(&format!("{path}/nested"))?, 0o755);
        assert_eq!(fixture::try_read_mode(&path)?, 0o755);
        assert!(!fs::exists(&stale_path)?);
        assert!(!fs::exists(&previous_path)?);
        assert!(!fs::exists(&temporary_path)?);
        Ok(())
    }

    #[test]
    fn a_tree_retains_a_link_whose_target_is_absent_or_its_own_ancestor_as_a_link()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("tree_links")?;
        let source = format!("{root}/store/stage");
        let dangling_source = format!("{source}/dangling");
        let cycle_source = format!("{source}/nested/cycle");
        fixture::try_create_text(&format!("{source}/nested/text"), "plain")?;
        symlink("/absent/target", &dangling_source)?;
        symlink("..", &cycle_source)?;
        let path = format!("{root}/etc/stage");
        let entry = fixture::file_factory(&path, &source, 0o644);

        let outcome = FileSystem.try_write_entry(&entry);

        let dangling_presence = FileSystem.try_read_presence(&format!("{path}/dangling"));
        let cycle_presence = FileSystem.try_read_presence(&format!("{path}/nested/cycle"));
        assert_eq!(outcome, Ok(()));
        assert_eq!(
            dangling_presence,
            Ok(Presence::Link {
                target: "/absent/target".to_owned()
            })
        );
        assert_eq!(
            cycle_presence,
            Ok(Presence::Link {
                target: "..".to_owned()
            })
        );
        Ok(())
    }

    #[test]
    fn a_tree_retains_a_name_that_is_no_text_byte_for_byte()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("tree_bytes")?;
        let source = format!("{root}/store/stage");
        fs::create_dir_all(&source)?;
        let name = OsStr::from_bytes(b"name\xff");
        let source_path = Path::new(&source).join(name);
        fs::write(&source_path, "bytes")?;
        let path = format!("{root}/etc/stage");
        let entry = fixture::file_factory(&path, &source, 0o644);

        let outcome = FileSystem.try_write_entry(&entry);

        let target_path = Path::new(&path).join(name);
        assert_eq!(outcome, Ok(()));
        assert_eq!(fs::read_to_string(&target_path)?, "bytes");
        Ok(())
    }

    #[test]
    fn a_file_whose_capabilities_cannot_be_set_leaves_neither_its_path_nor_its_temporary_copy()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("capabilities_refusal")?;
        let source = format!("{root}/store/ping");
        fixture::try_create_text(&source, "program")?;
        let path = format!("{root}/usr/bin/ping");
        let capabilities = Capabilities::try_from("cap_net_raw+ep")?;
        let entry = Entry::from(EntryParts {
            path: path.clone(),
            content: Content::File {
                source,
                mode: Mode::from(0o4755),
                capabilities: Some(capabilities),
            },
        });

        let outcome = FileSystem.try_write_entry(&entry);

        let temporary_path = format!("{path}.cymenixos-entry");
        assert!(outcome.is_err(), "{outcome:?}");
        assert!(!fs::exists(&temporary_path)?);
        assert!(!fs::exists(&path)?);
        Ok(())
    }

    #[test]
    fn capabilities_raised_into_the_effective_set_become_the_attribute_setcap_writes() {
        let capabilities = Capabilities::try_from("cap_net_raw+ep");

        let attribute = capabilities.map(|value| encode_capabilities(&value));

        let expectation = vec![
            0x01, 0, 0, 0x02, 0, 0x20, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        ];
        assert_eq!(attribute, Ok(expectation));
    }

    #[test]
    fn capabilities_outside_the_effective_set_and_above_the_first_word_fill_the_second_word() {
        let capabilities = Capabilities::try_from("cap_sys_nice,cap_checkpoint_restore+p");

        let attribute = capabilities.map(|value| encode_capabilities(&value));

        let expectation = vec![
            0, 0, 0, 0x02, 0, 0, 0x80, 0, 0, 0, 0, 0, 0, 0x01, 0, 0, 0, 0, 0, 0,
        ];
        assert_eq!(attribute, Ok(expectation));
    }

    #[test]
    fn capabilities_of_a_file_whose_source_is_a_directory_are_an_error()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("capabilities_tree")?;
        let source = format!("{root}/store/stage");
        let text_source = format!("{source}/text");
        fixture::try_create_text(&text_source, "plain")?;
        let path = format!("{root}/usr/bin/stage");
        let capabilities = Capabilities::try_from("cap_sys_nice+ep")?;
        let entry = Entry::from(EntryParts {
            path: path.clone(),
            content: Content::File {
                source: source.clone(),
                mode: Mode::from(0o755),
                capabilities: Some(capabilities),
            },
        });

        let outcome = FileSystem.try_write_entry(&entry);

        let presence = FileSystem.try_read_presence(&path);
        let expectation = Err(Error::from(ErrorParts {
            path: path.clone(),
            description: format!("capabilities cap_sys_nice=ep on directory {source}"),
        }));
        assert_eq!(outcome, expectation);
        assert_eq!(presence, Ok(Presence::Absence));
        Ok(())
    }

    #[test]
    fn a_directory_is_created_with_its_parents_and_its_mode()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("directory_absent")?;
        let path = format!("{root}/var/lib/state");
        let entry = fixture::directory_factory(&path, 0o700);

        let outcome = FileSystem.try_write_entry(&entry);

        assert_eq!(outcome, Ok(()));
        assert_eq!(fixture::try_read_mode(&path)?, 0o700);
        Ok(())
    }

    #[test]
    fn a_directory_that_exists_retains_its_content_and_receives_its_mode()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("directory_present")?;
        let path = format!("{root}/root");
        let notes_path = format!("{path}/notes");
        fixture::try_create_text(&notes_path, "state")?;
        let entry = fixture::directory_factory(&path, 0o700);

        let outcome = FileSystem.try_write_entry(&entry);

        assert_eq!(outcome, Ok(()));
        assert_eq!(fixture::try_read_mode(&path)?, 0o700);
        assert_eq!(fs::read_to_string(&notes_path)?, "state");
        Ok(())
    }

    #[test]
    fn a_directory_replaces_a_link() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("directory_replacing_link")?;
        let path = format!("{root}/usr/bin");
        try_create_parent(&path)?;
        symlink("elsewhere", &path)?;
        let entry = fixture::directory_factory(&path, 0o755);

        let outcome = FileSystem.try_write_entry(&entry);

        let presence = FileSystem.try_read_presence(&path);
        assert_eq!(outcome, Ok(()));
        assert_eq!(presence, Ok(Presence::Entry));
        assert!(fs::metadata(&path)?.is_dir());
        Ok(())
    }

    #[test]
    fn a_mirror_is_never_written() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("mirror")?;
        let path = format!("{root}/usr/bin");
        let entry = Entry::from(EntryParts {
            path: path.clone(),
            content: Content::Mirror {
                source: "/nix/store/a-programs/bin".to_owned(),
            },
        });

        let outcome = FileSystem.try_write_entry(&entry);

        let expectation = Err(Error::from(ErrorParts {
            path,
            description: "mirror not expanded".to_owned(),
        }));
        assert_eq!(outcome, expectation);
        Ok(())
    }

    #[test]
    fn a_removal_deletes_a_link_a_file_and_a_whole_tree() -> Result<(), Box<dyn core::error::Error>>
    {
        let root = fixture::try_create_root("removal")?;
        let link_path = format!("{root}/link");
        let file_path = format!("{root}/file");
        let tree_path = format!("{root}/tree");
        let inner_path = format!("{tree_path}/inner/file");
        symlink("target", &link_path)?;
        fixture::try_create_text(&file_path, "content")?;
        fixture::try_create_text(&inner_path, "content")?;

        let link = FileSystem.try_remove_entry(&link_path);
        let file = FileSystem.try_remove_entry(&file_path);
        let tree = FileSystem.try_remove_entry(&tree_path);

        assert_eq!(link, Ok(()));
        assert_eq!(file, Ok(()));
        assert_eq!(tree, Ok(()));
        assert_eq!(
            FileSystem.try_read_entry_names(&root),
            Ok(Vec::<String>::new())
        );
        Ok(())
    }

    #[test]
    fn a_removal_of_an_absent_path_succeeds() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("removal_absent")?;
        let path = format!("{root}/absent");

        let outcome = FileSystem.try_remove_entry(&path);

        assert_eq!(outcome, Ok(()));
        Ok(())
    }

    #[test]
    fn the_entry_names_of_a_directory_come_sorted() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("names")?;
        let shell_path = format!("{root}/sh");
        let environment_path = format!("{root}/env");
        let alias_path = format!("{root}/alias");
        fixture::try_create_text(&shell_path, "")?;
        fixture::try_create_text(&environment_path, "")?;
        symlink("env", &alias_path)?;

        let names = FileSystem.try_read_entry_names(&root);

        let expectation = vec!["alias".to_owned(), "env".to_owned(), "sh".to_owned()];
        assert_eq!(names, Ok(expectation));
        Ok(())
    }

    #[test]
    fn a_path_that_is_absent_shows_its_absence() -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("presence")?;
        let path = format!("{root}/absent");

        let presence = FileSystem.try_read_presence(&path);

        assert_eq!(presence, Ok(Presence::Absence));
        Ok(())
    }

    #[test]
    fn a_mirror_makes_the_target_the_source_and_retains_every_excluded_path()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("mirror")?;
        let source = format!("{root}/boot");
        let target = format!("{root}/snapshot");
        fixture::try_create_text(&format!("{source}/grub/grub.cfg"), "menu of a")?;
        fixture::try_create_text(&format!("{source}/grub/grub.cfg.sig"), "signature of a")?;
        fixture::try_create_text(&format!("{source}/files/kernel"), "kernel of the source")?;
        symlink(".", format!("{source}/boot"))?;
        fixture::try_create_text(&format!("{target}/grub/grub.cfg"), "menu of b")?;
        fixture::try_create_text(&format!("{target}/stray"), "stray")?;
        fixture::try_create_text(&format!("{target}/files/kernel"), "kernel of the target")?;
        let excluded_paths = vec!["files".to_owned()];

        let outcome = FileSystem.try_mirror_directory(&source, &target, &excluded_paths);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            fs::read_to_string(format!("{target}/grub/grub.cfg"))?,
            "menu of a"
        );
        assert_eq!(
            fs::read_to_string(format!("{target}/grub/grub.cfg.sig"))?,
            "signature of a"
        );
        assert_eq!(
            fs::read_to_string(format!("{target}/files/kernel"))?,
            "kernel of the target"
        );
        assert_eq!(fs::read_link(format!("{target}/boot"))?, Path::new("."));
        assert!(!fs::exists(format!("{target}/stray"))?);
        Ok(())
    }

    #[test]
    fn a_mirror_of_an_absent_source_empties_the_target_but_its_excluded_paths()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("mirror_absent")?;
        let source = format!("{root}/absent");
        let target = format!("{root}/boot");
        fixture::try_create_text(&format!("{target}/grub/grub.cfg"), "menu")?;
        fixture::try_create_text(&format!("{target}/cymenixos/files/kernel"), "kernel")?;
        let excluded_paths = vec!["cymenixos/files".to_owned()];

        let outcome = FileSystem.try_mirror_directory(&source, &target, &excluded_paths);

        assert_eq!(outcome, Ok(()));
        assert!(!fs::exists(format!("{target}/grub"))?);
        assert_eq!(
            fs::read_to_string(format!("{target}/cymenixos/files/kernel"))?,
            "kernel"
        );
        Ok(())
    }

    #[test]
    fn the_nodes_of_a_package_name_its_root_its_directories_files_and_links()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("package_nodes")?;
        let package = format!("{root}/package");
        fixture::try_create_text(&format!("{package}/bin/tool"), "tool")?;
        fs::set_permissions(
            format!("{package}/bin/tool"),
            fs::Permissions::from_mode(0o555),
        )?;
        fixture::try_create_text(&format!("{package}/share/text"), "text")?;
        symlink("../bin/tool", format!("{package}/share/tool"))?;

        let nodes = FileSystem.try_read_source_nodes(&package)?;

        let summary: Vec<(String, SourceKind)> = nodes
            .iter()
            .map(|node| (node.path().to_owned(), node.kind().clone()))
            .collect();
        assert_eq!(
            summary,
            [
                (String::new(), SourceKind::Directory),
                ("bin".to_owned(), SourceKind::Directory),
                ("bin/tool".to_owned(), SourceKind::ExecutableFile),
                ("share".to_owned(), SourceKind::Directory),
                ("share/text".to_owned(), SourceKind::PlainFile),
                (
                    "share/tool".to_owned(),
                    SourceKind::Link {
                        target: "../bin/tool".to_owned()
                    }
                ),
            ]
        );
        Ok(())
    }

    #[test]
    fn a_tree_retains_a_link_into_the_hierarchy_as_a_link_and_copies_nothing_behind_it()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("tree_hierarchy_link")?;
        let program = format!("{root}/usr/lib/package/bin/program");
        fixture::try_create_text(&program, "program")?;
        let source = format!("{root}/programs");
        try_create_parent(&format!("{source}/bin/program"))?;
        symlink(&program, format!("{source}/bin/program"))?;
        let path = format!("{root}/home/profile");
        let entry = fixture::file_factory(&path, &source, 0o755);

        FileSystem.try_write_entry(&entry)?;

        let target = fs::read_link(format!("{path}/bin/program"))?;
        assert_eq!(target.display().to_string(), program);
        Ok(())
    }

    #[test]
    fn a_package_of_a_single_file_is_one_node_at_its_root()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("package_single_file")?;
        let package = format!("{root}/logind.conf");
        fixture::try_create_text(&package, "[Login]")?;

        let nodes = FileSystem.try_read_source_nodes(&package)?;

        let summary: Vec<(String, SourceKind)> = nodes
            .iter()
            .map(|node| (node.path().to_owned(), node.kind().clone()))
            .collect();
        assert_eq!(summary, [(String::new(), SourceKind::PlainFile)]);
        Ok(())
    }

    #[test]
    fn a_file_from_a_source_without_the_right_to_write_takes_its_own_mode()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("read_only_source")?;
        let source = format!("{root}/source/gpg-agent.conf");
        let path = format!("{root}/home/gpg-agent.conf");
        fixture::try_create_text(&source, "pinentry-program pinentry")?;
        fs::set_permissions(&source, fs::Permissions::from_mode(0o444))?;
        let entry = Entry::from(EntryParts {
            path: path.clone(),
            content: Content::File {
                source,
                mode: Mode::from(0o644),
                capabilities: None,
            },
        });

        let outcome = FileSystem.try_write_entry(&entry);

        assert_eq!(outcome, Ok(()));
        assert_eq!(fs::read_to_string(&path)?, "pinentry-program pinentry");
        assert_eq!(fixture::try_read_mode(&path)?, 0o644);
        Ok(())
    }

    #[test]
    fn a_package_file_creates_its_directory_where_it_is_absent()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("package_file_directory")?;
        let source = format!("{root}/source/flavors.json");
        let path = format!("{root}/usr/lib/aaaa-flavors.json");
        fixture::try_create_text(&source, "{}")?;
        let package_file = PackageFile::from(PackageFileParts {
            path: path.clone(),
            source,
            rewriting: rewriting_factory(),
        });

        let outcome = FileSystem.try_write_package_file(&package_file);

        assert_eq!(outcome, Ok(()));
        assert_eq!(fs::read_to_string(&path)?, "{}");
        Ok(())
    }

    #[test]
    fn a_package_file_is_writable_with_its_data_and_is_current_until_it_changes()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("package_file")?;
        let source = format!("{root}/source/tool");
        let path = format!("{root}/usr/lib/package/tool");
        fixture::try_create_text(&source, "#!/nix/store/a/bin/sh")?;
        fs::set_permissions(&source, fs::Permissions::from_mode(0o555))?;
        try_create_parent(&path)?;
        let package_file = PackageFile::from(PackageFileParts {
            path: path.clone(),
            source: source.clone(),
            rewriting: rewriting_factory(),
        });

        let stale_currency = FileSystem.try_read_copy_currency(&source, &path)?;
        FileSystem.try_write_package_file(&package_file)?;
        let current_text = fs::read_to_string(&path)?;
        let current_currency = FileSystem.try_read_copy_currency(&source, &path)?;
        fs::write(&path, "#!/usr/lib///b/bin/sh")?;
        let changed_currency = FileSystem.try_read_copy_currency(&source, &path)?;

        assert_eq!(stale_currency, CopyCurrency::Stale);
        assert_eq!(current_currency, CopyCurrency::Current);
        assert_eq!(changed_currency, CopyCurrency::Stale);
        assert_eq!(fixture::try_read_mode(&path)?, 0o755);
        assert_eq!(current_text, "#!/usr/lib///a/bin/sh");
        Ok(())
    }

    #[test]
    fn a_package_file_streams_a_reference_beyond_the_first_chunk_into_its_location()
    -> Result<(), Box<dyn core::error::Error>> {
        let root = fixture::try_create_root("package_file_stream")?;
        let source = format!("{root}/source/ballast");
        let path = format!("{root}/usr/lib/package/ballast");
        let padding = "x".repeat(3 << 20);
        fixture::try_create_text(&source, &format!("{padding}#!/nix/store/a/bin/sh"))?;
        let package_file = PackageFile::from(PackageFileParts {
            path: path.clone(),
            source,
            rewriting: rewriting_factory(),
        });

        FileSystem.try_write_package_file(&package_file)?;

        assert_eq!(
            fs::read_to_string(&path)?,
            format!("{padding}#!/usr/lib///a/bin/sh")
        );
        Ok(())
    }
}
