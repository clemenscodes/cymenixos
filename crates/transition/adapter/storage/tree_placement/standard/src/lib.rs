mod error;

use std::fs;
use std::fs::DirBuilder;
use std::fs::File;
use std::fs::OpenOptions;
use std::io;
use std::io::ErrorKind;
use std::os::unix::fs as unix_fs;
use std::os::unix::fs::DirBuilderExt;
use std::os::unix::fs::MetadataExt;
use std::os::unix::fs::OpenOptionsExt;
use std::os::unix::fs::PermissionsExt;
use std::path::Path;
use std::path::PathBuf;

use domain_driven_design_core::adapter::Adapter;
use domain_driven_design_core::layer::InfrastructureLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::port::DrivenPort;
use domain_driven_design_core::port::Port;
use transition_application::port::storage::tree_placement;
use transition_application::port::storage::tree_placement::CopyOwnership;

pub use error::Error;
use error::parts::ErrorParts;

const DIRECTORY_MODE: u32 = 0o755;
const FILE_MODE: u32 = 0o644;
const EXECUTABLE_MODE: u32 = 0o755;
const SECRET_DIRECTORY_MODE: u32 = 0o700;
const SECRET_MODE: u32 = 0o400;
const OWNER_EXECUTION_BIT: u32 = 0o100;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct TreePlacement;

impl From<()> for TreePlacement {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for TreePlacement {
    type Layer = InfrastructureLayer;
}

impl Adapter for TreePlacement {}

impl Port for TreePlacement {}

impl DrivenPort for TreePlacement {}

fn path_error(path: &Path, source: &io::Error) -> Error {
    Error::from(ErrorParts {
        path: path.display().to_string(),
        description: source.to_string(),
    })
}

fn try_create_directory(path: &Path, mode: u32) -> Result<(), Error> {
    DirBuilder::new()
        .recursive(true)
        .mode(mode)
        .create(path)
        .map_err(|source| path_error(path, &source))
}

fn try_remove_file(path: &Path) -> Result<(), Error> {
    match fs::remove_file(path) {
        Ok(()) => Ok(()),
        Err(source) if source.kind() == ErrorKind::NotFound => Ok(()),
        Err(source) => Err(path_error(path, &source)),
    }
}

fn try_copy_file(source_path: &Path, target_path: &Path, mode: u32) -> Result<(), Error> {
    try_remove_file(target_path)?;
    let mut source_file =
        File::open(source_path).map_err(|source| path_error(source_path, &source))?;
    let mut target_file = OpenOptions::new()
        .write(true)
        .create_new(true)
        .mode(mode)
        .open(target_path)
        .map_err(|source| path_error(target_path, &source))?;
    io::copy(&mut source_file, &mut target_file)
        .map_err(|source| path_error(target_path, &source))?;
    Ok(())
}

fn try_copy_entry(
    source_path: &Path,
    target_path: &Path,
    ownership: CopyOwnership,
) -> Result<(), Error> {
    let metadata =
        fs::symlink_metadata(source_path).map_err(|cause| path_error(source_path, &cause))?;
    let file_type = metadata.file_type();
    if file_type.is_symlink() {
        let link = fs::read_link(source_path).map_err(|cause| path_error(source_path, &cause))?;
        try_remove_file(target_path)?;
        unix_fs::symlink(&link, target_path).map_err(|cause| path_error(target_path, &cause))?;
    } else if file_type.is_dir() {
        try_create_directory(target_path, SECRET_DIRECTORY_MODE)?;
        let entries = fs::read_dir(source_path).map_err(|cause| path_error(source_path, &cause))?;
        for maybe_entry in entries {
            let entry = maybe_entry.map_err(|cause| path_error(source_path, &cause))?;
            try_copy_entry(
                &entry.path(),
                &target_path.join(entry.file_name()),
                ownership,
            )?;
        }
    } else {
        try_copy_file(source_path, target_path, SECRET_DIRECTORY_MODE)?;
    }
    let (user, group) = match ownership {
        CopyOwnership::Source => (metadata.uid(), metadata.gid()),
        CopyOwnership::Account { identifier } => (identifier, identifier),
    };
    unix_fs::lchown(target_path, Some(user), Some(group))
        .map_err(|cause| path_error(target_path, &cause))?;
    if !file_type.is_symlink() {
        let permissions = fs::Permissions::from_mode(metadata.mode() & 0o7777);
        fs::set_permissions(target_path, permissions)
            .map_err(|cause| path_error(target_path, &cause))?;
    }
    Ok(())
}

impl tree_placement::TreePlacement for TreePlacement {
    type Error = Error;

    fn try_place_tree(&self, source: &str, target: &str) -> Result<(), Self::Error> {
        let source_root = PathBuf::from(source);
        let target_root = PathBuf::from(target);
        try_create_directory(&target_root, DIRECTORY_MODE)?;
        let mut pending = vec![source_root.clone()];
        while let Some(directory) = pending.pop() {
            let entries =
                fs::read_dir(&directory).map_err(|cause| path_error(&directory, &cause))?;
            for maybe_entry in entries {
                let entry = maybe_entry.map_err(|cause| path_error(&directory, &cause))?;
                let source_path = entry.path();
                let relative_path = source_path.strip_prefix(&source_root).map_err(|cause| {
                    Error::from(ErrorParts {
                        path: source_path.display().to_string(),
                        description: cause.to_string(),
                    })
                })?;
                let target_path = target_root.join(relative_path);
                let metadata =
                    fs::metadata(&source_path).map_err(|cause| path_error(&source_path, &cause))?;
                if metadata.is_dir() {
                    try_create_directory(&target_path, DIRECTORY_MODE)?;
                    pending.push(source_path);
                } else if metadata.permissions().mode() & OWNER_EXECUTION_BIT == 0 {
                    try_copy_file(&source_path, &target_path, FILE_MODE)?;
                } else {
                    try_copy_file(&source_path, &target_path, EXECUTABLE_MODE)?;
                }
            }
        }
        Ok(())
    }

    fn try_copy_tree(
        &self,
        source: &str,
        target: &str,
        ownership: CopyOwnership,
    ) -> Result<(), Self::Error> {
        let target_path = Path::new(target);
        if let Some(parent) = target_path.parent() {
            try_create_directory(parent, DIRECTORY_MODE)?;
        }
        try_copy_entry(Path::new(source), target_path, ownership)
    }

    fn try_place_secret(&self, source: &str, target: &str) -> Result<(), Self::Error> {
        let source_path = Path::new(source);
        let target_path = Path::new(target);
        if let Some(parent) = target_path.parent() {
            try_create_directory(parent, SECRET_DIRECTORY_MODE)?;
        }
        try_copy_file(source_path, target_path, SECRET_MODE)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs::Permissions;
    use tree_placement::TreePlacement as _;

    type Outcome = Result<(), Box<dyn core::error::Error>>;

    fn directory_factory(purpose: &str) -> PathBuf {
        let process_identifier = std::process::id();
        let directory_name = format!("cymenixos-tree-placement-{purpose}-{process_identifier}");
        std::env::temp_dir().join(directory_name)
    }

    fn try_read_mode(path: &Path) -> Result<u32, io::Error> {
        let metadata = fs::metadata(path)?;
        Ok(metadata.permissions().mode() & 0o7777)
    }

    #[test]
    fn a_tree_from_the_store_becomes_writable_and_keeps_its_executables() -> Outcome {
        let directory = directory_factory("tree");
        let source = directory.join("source");
        let target = directory.join("target");
        let source_boot = source.join("EFI/BOOT");
        let source_loader = source_boot.join("BOOTX64.EFI");
        let source_program = source.join("install");
        let target_boot = target.join("EFI/BOOT");
        let target_loader = target_boot.join("BOOTX64.EFI");
        let target_program = target.join("install");
        let target_efi = target.join("EFI");
        let read_only_permissions = Permissions::from_mode(0o444);
        let executable_permissions = Permissions::from_mode(0o555);
        fs::create_dir_all(&source_boot)?;
        fs::write(&source_loader, "loader")?;
        fs::write(&source_program, "program")?;
        fs::set_permissions(&source_loader, read_only_permissions)?;
        fs::set_permissions(&source_program, executable_permissions)?;
        fs::create_dir_all(&target_boot)?;
        fs::write(&target_loader, "old")?;
        let tree_placement = TreePlacement::from(());
        let source_text = source.display().to_string();
        let target_text = target.display().to_string();

        tree_placement.try_place_tree(&source_text, &target_text)?;

        let loader_text = fs::read_to_string(&target_loader)?;
        let loader_mode = try_read_mode(&target_loader)?;
        let program_mode = try_read_mode(&target_program)?;
        let directory_mode = try_read_mode(&target_efi)?;
        fs::remove_dir_all(&directory)?;
        assert_eq!(loader_text, "loader");
        assert_eq!(loader_mode, 0o644);
        assert_eq!(program_mode, 0o755);
        assert_eq!(directory_mode, 0o755);
        Ok(())
    }

    #[test]
    fn a_secret_only_its_owner_reads_below_directories_only_its_owner_enters() -> Outcome {
        let directory = directory_factory("secret");
        let source = directory.join("key");
        let parent = directory.join("root/var");
        let target = parent.join("lib/key");
        fs::create_dir_all(&directory)?;
        fs::write(&source, "secret")?;
        let tree_placement = TreePlacement::from(());
        let source_text = source.display().to_string();
        let target_text = target.display().to_string();

        tree_placement.try_place_secret(&source_text, &target_text)?;

        let secret_text = fs::read_to_string(&target)?;
        let secret_mode = try_read_mode(&target)?;
        let parent_mode = try_read_mode(&parent)?;
        fs::remove_dir_all(&directory)?;
        assert_eq!(secret_text, "secret");
        assert_eq!(secret_mode, 0o400);
        assert_eq!(parent_mode, 0o700);
        Ok(())
    }
}
