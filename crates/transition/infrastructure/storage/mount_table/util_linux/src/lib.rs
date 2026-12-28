mod error;

use std::fs::DirBuilder;
use std::os::unix::fs::DirBuilderExt;
use std::path::Path;
use std::process::Command;
use std::process::Output;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::mount_table;
use transition_application::storage::declaration::device_path::DevicePath;
use transition_application::storage::mount_presence::MountPresence;

pub use error::Error;

const MOUNTPOINT_PROGRAM: &str = "mountpoint";
const MOUNT_PROGRAM: &str = "mount";
const UMOUNT_PROGRAM: &str = "umount";
const QUIET_OPTION: &str = "--quiet";
const TYPE_OPTION: &str = "--types";
const SYSTEM_PARTITION_TYPE: &str = "vfat";
const RECURSIVE_OPTION: &str = "--recursive";
const LAZY_OPTION: &str = "--lazy";
const MOUNT_ABSENCE_STATUS: i32 = 32;
const DIRECTORY_MODE: u32 = 0o700;
const SYSTEM_TREE_MODE: u32 = 0o755;
const SYSTEM_TREES: [&str; 4] = ["/dev", "/proc", "/sys", "/run"];
const RECURSIVE_BIND_OPTION: &str = "--rbind";
const RECURSIVE_SLAVE_OPTION: &str = "--make-rslave";
const FIRMWARE_DIRECTORY: &str = "/sys/firmware/efi";
const FIRMWARE_VARIABLE_DIRECTORY: &str = "/sys/firmware/efi/efivars";
const FIRMWARE_VARIABLE_TYPE: &str = "efivarfs";
const STORE_DIRECTORY: &str = "/nix/store";
const OVERLAY_TYPE: &str = "overlay";
const OPTION_OPTION: &str = "--options";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct MountTable;

impl From<()> for MountTable {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for MountTable {
    type Layer = InfrastructureLayer;
}

impl Adapter for MountTable {}

impl Port for MountTable {}

impl DrivenPort for MountTable {}

fn invocation_text(program: &str, arguments: &[&str]) -> String {
    let mut words = vec![program];
    words.extend_from_slice(arguments);
    words.join(" ")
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

fn try_start_program(program: &str, arguments: &[&str]) -> Result<Output, Error> {
    Command::new(program)
        .args(arguments)
        .output()
        .map_err(|source| Error::Start {
            invocation: invocation_text(program, arguments),
            description: source.to_string(),
        })
}

const STORE_LEAVING_ARGUMENTS: [&str; 2] = [LAZY_OPTION, STORE_DIRECTORY];

fn store_join_options(root: &str) -> String {
    format!("lowerdir={STORE_DIRECTORY}:{root}{STORE_DIRECTORY}")
}

fn try_run_program(program: &str, arguments: &[&str]) -> Result<(), Error> {
    let output = try_start_program(program, arguments)?;
    if output.status.success() {
        Ok(())
    } else {
        let invocation = invocation_text(program, arguments);
        Err(status_error(invocation, &output))
    }
}

impl MountTable {
    fn try_mount_firmware_variables(self) -> Result<(), Error> {
        let firmware_existence = Path::new(FIRMWARE_DIRECTORY)
            .try_exists()
            .map_err(|source| Error::Directory {
                path: FIRMWARE_DIRECTORY.to_owned(),
                description: source.to_string(),
            })?;
        if !firmware_existence {
            return Ok(());
        }
        let presence =
            mount_table::MountTable::try_read_mount_presence(&self, FIRMWARE_VARIABLE_DIRECTORY)?;
        if presence == MountPresence::Presence {
            return Ok(());
        }
        let arguments = [
            TYPE_OPTION,
            FIRMWARE_VARIABLE_TYPE,
            FIRMWARE_VARIABLE_TYPE,
            FIRMWARE_VARIABLE_DIRECTORY,
        ];
        try_run_program(MOUNT_PROGRAM, &arguments)
    }
}

impl mount_table::MountTable for MountTable {
    type Error = Error;

    fn try_read_mount_presence(&self, path: &str) -> Result<MountPresence, Self::Error> {
        let existence = Path::new(path)
            .try_exists()
            .map_err(|source| Error::Directory {
                path: path.to_owned(),
                description: source.to_string(),
            })?;
        if !existence {
            return Ok(MountPresence::Absence);
        }
        let arguments = [QUIET_OPTION, path];
        let output = try_start_program(MOUNTPOINT_PROGRAM, &arguments)?;
        if output.status.success() {
            return Ok(MountPresence::Presence);
        }
        if output.status.code() == Some(MOUNT_ABSENCE_STATUS) {
            return Ok(MountPresence::Absence);
        }
        let invocation = invocation_text(MOUNTPOINT_PROGRAM, &arguments);
        Err(status_error(invocation, &output))
    }

    fn try_mount_system_partition(
        &self,
        device: &DevicePath,
        path: &str,
    ) -> Result<(), Self::Error> {
        DirBuilder::new()
            .recursive(true)
            .mode(DIRECTORY_MODE)
            .create(path)
            .map_err(|source| Error::Directory {
                path: path.to_owned(),
                description: source.to_string(),
            })?;
        let arguments = [TYPE_OPTION, SYSTEM_PARTITION_TYPE, device.text(), path];
        try_run_program(MOUNT_PROGRAM, &arguments)
    }

    fn try_bind_system_trees(&self, root: &str) -> Result<(), Self::Error> {
        self.try_mount_firmware_variables()?;
        for tree in SYSTEM_TREES {
            let target = format!("{root}{tree}");
            DirBuilder::new()
                .recursive(true)
                .mode(SYSTEM_TREE_MODE)
                .create(&target)
                .map_err(|source| Error::Directory {
                    path: target.clone(),
                    description: source.to_string(),
                })?;
            if self.try_read_mount_presence(&target)? == MountPresence::Presence {
                continue;
            }
            try_run_program(MOUNT_PROGRAM, &[RECURSIVE_BIND_OPTION, tree, &target])?;
            try_run_program(MOUNT_PROGRAM, &[RECURSIVE_SLAVE_OPTION, &target])?;
        }
        Ok(())
    }

    fn try_unmount(&self, path: &str) -> Result<(), Self::Error> {
        let arguments = [path];
        try_run_program(UMOUNT_PROGRAM, &arguments)
    }

    fn try_join_store(&self, root: &str) -> Result<(), Self::Error> {
        let options = store_join_options(root);
        try_run_program(
            MOUNT_PROGRAM,
            &[
                TYPE_OPTION,
                OVERLAY_TYPE,
                OPTION_OPTION,
                &options,
                OVERLAY_TYPE,
                STORE_DIRECTORY,
            ],
        )
    }

    fn try_leave_store(&self) -> Result<(), Self::Error> {
        try_run_program(UMOUNT_PROGRAM, &STORE_LEAVING_ARGUMENTS)
    }

    fn try_unmount_tree(&self, path: &str) -> Result<(), Self::Error> {
        match self.try_read_mount_presence(path)? {
            MountPresence::Presence => {
                let arguments = [RECURSIVE_OPTION, path];
                try_run_program(UMOUNT_PROGRAM, &arguments)
            }
            MountPresence::Absence => Ok(()),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use mount_table::MountTable as _;

    #[test]
    fn the_joined_store_is_left_even_while_a_program_started_from_it_runs() {
        assert_eq!(STORE_LEAVING_ARGUMENTS, ["--lazy", "/nix/store"]);
    }

    #[test]
    fn the_joined_store_reads_the_store_of_the_memory_first_and_that_of_the_root_after_it() {
        let root = "/mnt";

        let options = store_join_options(root);

        assert_eq!(options, "lowerdir=/nix/store:/mnt/nix/store");
    }

    #[test]
    fn a_path_that_does_not_exist_is_no_mount_point() -> Result<(), Error> {
        let mount_table = MountTable::from(());
        let process_identifier = std::process::id();
        let path = format!("/nonexistent/cymenixos-mount-{process_identifier}");

        let presence = mount_table.try_read_mount_presence(&path)?;

        assert_eq!(presence, MountPresence::Absence);
        Ok(())
    }
}
