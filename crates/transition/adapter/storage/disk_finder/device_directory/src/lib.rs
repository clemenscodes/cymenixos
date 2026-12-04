mod error;
mod link_name;

use core::time::Duration;
use std::fs;
use std::io::ErrorKind;
use std::path::Path;
use std::path::PathBuf;
use std::thread;

use domain_driven_design_core::adapter::Adapter;
use domain_driven_design_core::layer::InfrastructureLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::port::DrivenPort;
use domain_driven_design_core::port::Port;
use transition_application::port::storage::disk_finder;
use transition_application::storage::device_presence::DevicePresence;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::disk_declaration::DiskDeclaration;
use transition_core_storage_declaration::partition_number::PartitionNumber;

pub use error::Error;
use link_name::LinkName;

const IDENTIFIER_DIRECTORY: &str = "/dev/disk/by-id";
const BLOCK_DIRECTORY: &str = "/sys/class/block";
const DEVICE_DIRECTORY: &str = "/dev";
const PARTITION_FILE_NAME: &str = "partition";
const SIZE_FILE_NAME: &str = "size";
const RETRY_INTERVAL: Duration = Duration::from_millis(250);
const RETRY_COUNT: u32 = 60;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct DiskFinder;

impl From<()> for DiskFinder {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for DiskFinder {
    type Layer = InfrastructureLayer;
}

impl Adapter for DiskFinder {}

impl Port for DiskFinder {}

impl DrivenPort for DiskFinder {}

fn read_error(path: &Path, source: &std::io::Error) -> Error {
    Error::Read {
        path: path.display().to_string(),
        description: source.to_string(),
    }
}

fn try_canonicalize_path(path: &Path) -> Result<PathBuf, Error> {
    fs::canonicalize(path).map_err(|source| read_error(path, &source))
}

fn try_read_device_name(device: &DevicePath) -> Result<String, Error> {
    let device_path = Path::new(device.text());
    let canonical_path = try_canonicalize_path(device_path)?;
    let maybe_name = canonical_path
        .file_name()
        .and_then(|name| name.to_str())
        .map(str::to_owned);
    maybe_name.ok_or_else(|| Error::Name {
        path: device.to_string(),
    })
}

fn try_list_disk_devices(disk: &DiskDeclaration) -> Result<Vec<PathBuf>, Error> {
    let directory = Path::new(IDENTIFIER_DIRECTORY);
    let entries = match fs::read_dir(directory) {
        Ok(entries) => entries,
        Err(source) if source.kind() == ErrorKind::NotFound => return Ok(Vec::new()),
        Err(source) => return Err(read_error(directory, &source)),
    };
    let mut devices: Vec<PathBuf> = Vec::new();
    for maybe_entry in entries {
        let entry = maybe_entry.map_err(|source| read_error(directory, &source))?;
        let entry_name = entry.file_name().to_string_lossy().into_owned();
        let link_name = LinkName::from(entry_name);
        if !link_name.designates(disk) {
            continue;
        }
        let link_path = entry.path();
        let device = try_canonicalize_path(&link_path)?;
        if !devices.contains(&device) {
            devices.push(device);
        }
    }
    Ok(devices)
}

fn try_read_partition_entry(
    disk: &DevicePath,
    number: PartitionNumber,
) -> Result<Option<String>, Error> {
    let disk_name = try_read_device_name(disk)?;
    let disk_directory = Path::new(BLOCK_DIRECTORY).join(&disk_name);
    let entries =
        fs::read_dir(&disk_directory).map_err(|source| read_error(&disk_directory, &source))?;
    for maybe_entry in entries {
        let entry = maybe_entry.map_err(|source| read_error(&disk_directory, &source))?;
        let entry_name = entry.file_name().to_string_lossy().into_owned();
        if !entry_name.starts_with(&disk_name) || entry_name == disk_name {
            continue;
        }
        let partition_path = entry.path().join(PARTITION_FILE_NAME);
        let partition_text = match fs::read_to_string(&partition_path) {
            Ok(text) => text,
            Err(source) if source.kind() == ErrorKind::NotFound => continue,
            Err(source) => return Err(read_error(&partition_path, &source)),
        };
        let number_text = number.to_string();
        if partition_text.trim() == number_text {
            return Ok(Some(entry_name));
        }
    }
    Ok(None)
}

fn try_read_node_presence(path: &Path) -> Result<DevicePresence, Error> {
    let existence = path
        .try_exists()
        .map_err(|source| read_error(path, &source))?;
    if existence {
        Ok(DevicePresence::Presence)
    } else {
        Ok(DevicePresence::Absence)
    }
}

impl disk_finder::DiskFinder for DiskFinder {
    type Error = Error;

    fn try_find_disk(&self, disk: &DiskDeclaration) -> Result<DevicePath, Self::Error> {
        for attempt in 0..=RETRY_COUNT {
            let devices = try_list_disk_devices(disk)?;
            match devices.as_slice() {
                [] => {
                    if attempt < RETRY_COUNT {
                        thread::sleep(RETRY_INTERVAL);
                    }
                }
                [device] => {
                    let device_text = device.display().to_string();
                    return Ok(DevicePath::from(device_text));
                }
                [..] => {
                    let device_texts = devices
                        .iter()
                        .map(|device| device.display().to_string())
                        .collect();
                    return Err(Error::Ambiguity {
                        serial: disk.serial().to_string(),
                        devices: device_texts,
                    });
                }
            }
        }
        Err(Error::DiskAbsence {
            serial: disk.serial().to_string(),
            directory: IDENTIFIER_DIRECTORY.to_owned(),
        })
    }

    fn try_read_partition_presence(
        &self,
        disk: &DevicePath,
        number: PartitionNumber,
    ) -> Result<DevicePresence, Self::Error> {
        match try_read_partition_entry(disk, number)? {
            Some(_) => Ok(DevicePresence::Presence),
            None => Ok(DevicePresence::Absence),
        }
    }

    fn try_find_partition(
        &self,
        disk: &DevicePath,
        number: PartitionNumber,
    ) -> Result<DevicePath, Self::Error> {
        for attempt in 0..=RETRY_COUNT {
            if let Some(entry_name) = try_read_partition_entry(disk, number)? {
                let node_path = Path::new(DEVICE_DIRECTORY).join(&entry_name);
                let node_presence = try_read_node_presence(&node_path)?;
                if node_presence == DevicePresence::Presence {
                    let node_text = node_path.display().to_string();
                    return Ok(DevicePath::from(node_text));
                }
            }
            if attempt < RETRY_COUNT {
                thread::sleep(RETRY_INTERVAL);
            }
        }
        Err(Error::PartitionAbsence {
            disk: disk.to_string(),
            partition_position: number.position(),
        })
    }

    fn try_read_device_presence(&self, device: &DevicePath) -> Result<DevicePresence, Self::Error> {
        let device_path = Path::new(device.text());
        try_read_node_presence(device_path)
    }

    fn try_read_sector_count(&self, device: &DevicePath) -> Result<u64, Self::Error> {
        let device_name = try_read_device_name(device)?;
        let size_path = Path::new(BLOCK_DIRECTORY)
            .join(&device_name)
            .join(SIZE_FILE_NAME);
        let size_text =
            fs::read_to_string(&size_path).map_err(|source| read_error(&size_path, &source))?;
        let trimmed_text = size_text.trim();
        trimmed_text
            .parse::<u64>()
            .map_err(|source| Error::SectorCount {
                path: size_path.display().to_string(),
                description: source.to_string(),
            })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use disk_finder::DiskFinder as _;

    #[test]
    fn a_path_that_does_not_exist_is_an_absent_device() -> Result<(), Error> {
        let finder = DiskFinder::from(());
        let process_identifier = std::process::id();
        let path_text = format!("/nonexistent/cymenixos-device-{process_identifier}");
        let device = DevicePath::from(path_text);

        let presence = finder.try_read_device_presence(&device)?;

        assert_eq!(presence, DevicePresence::Absence);
        Ok(())
    }

    #[test]
    fn the_temporary_directory_is_a_present_device() -> Result<(), Error> {
        let finder = DiskFinder::from(());
        let directory = std::env::temp_dir();
        let directory_text = directory.display().to_string();
        let device = DevicePath::from(directory_text);

        let presence = finder.try_read_device_presence(&device)?;

        assert_eq!(presence, DevicePresence::Presence);
        Ok(())
    }
}
