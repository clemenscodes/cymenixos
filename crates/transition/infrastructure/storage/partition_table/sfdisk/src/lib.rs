mod error;
mod inventory_document;
mod script;

use std::fs;
use std::io::Write;
use std::os::unix::fs::FileTypeExt;
use std::process::Command;
use std::process::Output;
use std::process::Stdio;
use std::thread;
use std::time::Duration;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::partition_table;
use transition_application::storage::arrangement::layout::Layout;
use transition_application::storage::declaration::device_path::DevicePath;
use transition_application::storage::declaration::partition_index::PartitionIndex;
use transition_application::storage::disk::Disk;
use transition_application::storage::disk::extent::Extent;
use transition_application::storage::disk::parts::DiskParts;
use transition_application::storage::disk::sector_size::SectorSize;
use transition_application::storage::inventory::Inventory;
use transition_application::storage::inventory::entry::Entry;
use transition_application::storage::size::quantity::Quantity;

pub use error::Error;
use inventory_document::InventoryDocument;
use script::Script;

const SFDISK_PROGRAM: &str = "sfdisk";
const BLOCKDEV_PROGRAM: &str = "blockdev";
const JSON_OPTION: &str = "--json";
const BYTE_COUNT_OPTION: &str = "--getsize64";
const SECTOR_SIZE_OPTION: &str = "--getss";
const WRITE_OPTIONS: [&str; 5] = ["--quiet", "--wipe", "never", "--wipe-partitions", "never"];
const TABLE_ABSENCE_MESSAGE: &str = "does not contain a recognized partition table";
const FILE_SECTOR_BYTE_COUNT: u64 = 512;
const REREAD_OPTION: &str = "--rereadpt";
const REREAD_ATTEMPTS: u32 = 50;
const REREAD_PAUSE: Duration = Duration::from_millis(100);

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct PartitionTable;

impl From<()> for PartitionTable {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for PartitionTable {
    type Layer = InfrastructureLayer;
}

impl Adapter for PartitionTable {}

impl Port for PartitionTable {}

impl DrivenPort for PartitionTable {}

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

fn try_start_program(program: &str, arguments: &[&str], input: &[u8]) -> Result<Output, Error> {
    let invocation = invocation_text(program, arguments);
    let mut child = Command::new(program)
        .args(arguments)
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .map_err(|source| Error::Start {
            invocation: invocation.clone(),
            description: source.to_string(),
        })?;
    let input_outcome = match child.stdin.take() {
        Some(mut standard_input) => standard_input.write_all(input),
        None => Ok(()),
    };
    let output = child.wait_with_output().map_err(|source| Error::Start {
        invocation: invocation.clone(),
        description: source.to_string(),
    })?;
    if output.status.success() {
        input_outcome.map_err(|source| Error::Input {
            invocation,
            description: source.to_string(),
        })?;
    }
    Ok(output)
}

fn try_capture_output(program: &str, arguments: &[&str]) -> Result<Vec<u8>, Error> {
    let output = try_start_program(program, arguments, &[])?;
    if output.status.success() {
        Ok(output.stdout)
    } else {
        let invocation = invocation_text(program, arguments);
        Err(status_error(invocation, &output))
    }
}

fn try_read_block_count(disk: &DevicePath, option: &str) -> Result<u64, Error> {
    let arguments = [option, disk.text()];
    let output = try_capture_output(BLOCKDEV_PROGRAM, &arguments)?;
    let text = String::from_utf8_lossy(&output);
    let trimmed_text = text.trim();
    trimmed_text
        .parse::<u64>()
        .map_err(|source| Error::ByteCount {
            invocation: invocation_text(BLOCKDEV_PROGRAM, &arguments),
            description: source.to_string(),
        })
}

fn try_compose_disk(
    disk: &DevicePath,
    byte_count: u64,
    sector_byte_count: u64,
) -> Result<Disk, Error> {
    let sector_size =
        SectorSize::try_from(sector_byte_count).map_err(|source| Error::SectorSize {
            path: disk.to_string(),
            description: source.to_string(),
        })?;
    let parts = DiskParts {
        capacity: Quantity::from(byte_count),
        sector_size,
    };
    Ok(Disk::from(parts))
}

fn try_reread_table(disk: &DevicePath) -> Result<(), Error> {
    let metadata = fs::metadata(disk.text()).map_err(|source| Error::Metadata {
        path: disk.to_string(),
        description: source.to_string(),
    })?;
    if !metadata.file_type().is_block_device() {
        return Ok(());
    }
    let arguments = [REREAD_OPTION, disk.text()];
    let mut output = try_start_program(BLOCKDEV_PROGRAM, &arguments, &[])?;
    let mut attempt = 1;
    while !output.status.success() && attempt < REREAD_ATTEMPTS {
        thread::sleep(REREAD_PAUSE);
        output = try_start_program(BLOCKDEV_PROGRAM, &arguments, &[])?;
        attempt += 1;
    }
    if output.status.success() {
        Ok(())
    } else {
        let invocation = invocation_text(BLOCKDEV_PROGRAM, &arguments);
        Err(status_error(invocation, &output))
    }
}

fn position_agreement(entry: &Entry, index: PartitionIndex) -> bool {
    let position = entry.position();
    u64::try_from(position).is_ok_and(|entry_position| entry_position == index.position())
}

impl partition_table::PartitionTable for PartitionTable {
    type Error = Error;

    fn try_read_disk(&self, disk: &DevicePath) -> Result<Disk, Self::Error> {
        let metadata = fs::metadata(disk.text()).map_err(|source| Error::Metadata {
            path: disk.to_string(),
            description: source.to_string(),
        })?;
        let file_type = metadata.file_type();
        if file_type.is_block_device() {
            let byte_count = try_read_block_count(disk, BYTE_COUNT_OPTION)?;
            let sector_byte_count = try_read_block_count(disk, SECTOR_SIZE_OPTION)?;
            try_compose_disk(disk, byte_count, sector_byte_count)
        } else if file_type.is_file() {
            let byte_count = metadata.len();
            try_compose_disk(disk, byte_count, FILE_SECTOR_BYTE_COUNT)
        } else {
            Err(Error::DeviceKind {
                path: disk.to_string(),
            })
        }
    }

    fn try_read_inventory(&self, disk: &DevicePath) -> Result<Inventory, Self::Error> {
        let arguments = [JSON_OPTION, disk.text()];
        let invocation = invocation_text(SFDISK_PROGRAM, &arguments);
        let output = try_start_program(SFDISK_PROGRAM, &arguments, &[])?;
        if !output.status.success() {
            let standard_error = String::from_utf8_lossy(&output.stderr);
            if standard_error.contains(TABLE_ABSENCE_MESSAGE) {
                return Ok(Inventory::Absence);
            }
            return Err(status_error(invocation, &output));
        }
        let text = String::from_utf8_lossy(&output.stdout);
        if text.trim().is_empty() {
            return Ok(Inventory::Absence);
        }
        let document: InventoryDocument =
            serde_json::from_str(&text).map_err(|source| Error::Decode {
                invocation,
                description: source.to_string(),
            })?;
        Inventory::try_from(document)
    }

    fn try_write_layout(&self, disk: &DevicePath, layout: &Layout) -> Result<(), Self::Error> {
        let script = Script::try_from(layout)?;
        let script_text = script.to_string();
        let mut arguments = WRITE_OPTIONS.to_vec();
        arguments.push(disk.text());
        let output = try_start_program(SFDISK_PROGRAM, &arguments, script_text.as_bytes())?;
        if !output.status.success() {
            let invocation = invocation_text(SFDISK_PROGRAM, &arguments);
            return Err(status_error(invocation, &output));
        }
        try_reread_table(disk)
    }

    fn try_read_extent(
        &self,
        disk: &DevicePath,
        index: PartitionIndex,
    ) -> Result<Extent, Self::Error> {
        let inventory = self.try_read_inventory(disk)?;
        let maybe_entry = inventory
            .entries()
            .iter()
            .find(|entry| position_agreement(entry, index));
        match maybe_entry {
            Some(entry) => Ok(entry.extent()),
            None => Err(Error::PartitionAbsence {
                disk: disk.to_string(),
                partition_position: index.position(),
            }),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use partition_table::PartitionTable as _;

    #[test]
    fn a_regular_file_is_a_disk_of_its_length_with_sectors_of_512_bytes()
    -> Result<(), Box<dyn core::error::Error>> {
        let process_identifier = std::process::id();
        let image_name = format!("cymenixos-disk-{process_identifier}");
        let image_path = std::env::temp_dir().join(image_name);
        let image = fs::File::create(&image_path)?;
        image.set_len(1024 * 1024)?;
        let image_text = image_path.display().to_string();
        let device = DevicePath::from(image_text);
        let partition_table = PartitionTable::from(());

        let disk = partition_table.try_read_disk(&device);

        fs::remove_file(&image_path)?;
        let disk_value = disk?;
        assert_eq!(disk_value.capacity().byte_count(), 1024 * 1024);
        assert_eq!(disk_value.sector_size().byte_count(), 512);
        assert_eq!(disk_value.sector_count(), 2048);
        Ok(())
    }

    #[test]
    fn a_directory_is_no_disk() {
        let directory = std::env::temp_dir();
        let directory_text = directory.display().to_string();
        let device = DevicePath::from(directory_text.as_str());
        let partition_table = PartitionTable::from(());

        let disk = partition_table.try_read_disk(&device);

        assert_eq!(
            disk,
            Err(Error::DeviceKind {
                path: directory_text
            })
        );
    }

    #[test]
    fn an_invocation_names_the_program_and_its_arguments() {
        let arguments = ["--json", "/dev/vda"];

        let invocation = invocation_text(SFDISK_PROGRAM, &arguments);

        assert_eq!(invocation, "sfdisk --json /dev/vda");
    }
}
