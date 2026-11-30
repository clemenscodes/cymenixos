mod error;

use std::fs::File;
use std::io::Read;
use std::io::Seek;
use std::io::SeekFrom;
use std::path::PathBuf;

use wrapper_application::port::target_source;

pub use error::Error;

const TARGET_MARKER: &str = "cymenixos-wrapper-target ";
const TRAILER_LIMIT: u64 = 4096 + 64;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TargetSource {
    executable: PathBuf,
}

impl From<()> for TargetSource {
    fn from((): ()) -> Self {
        let executable = PathBuf::from("/proc/self/exe");
        Self { executable }
    }
}

impl From<PathBuf> for TargetSource {
    fn from(executable: PathBuf) -> Self {
        Self { executable }
    }
}

impl TargetSource {
    fn executable_error(&self, description: &impl core::fmt::Display) -> Error {
        Error {
            path: self.executable.display().to_string(),
            description: description.to_string(),
        }
    }

    fn try_read_tail(&self) -> Result<Vec<u8>, Error> {
        let mut file =
            File::open(&self.executable).map_err(|source| self.executable_error(&source))?;
        let metadata = file
            .metadata()
            .map_err(|source| self.executable_error(&source))?;
        let tail_start = metadata.len().saturating_sub(TRAILER_LIMIT);
        let start = SeekFrom::Start(tail_start);
        file.seek(start)
            .map_err(|source| self.executable_error(&source))?;
        let mut tail = Vec::new();
        file.read_to_end(&mut tail)
            .map_err(|source| self.executable_error(&source))?;
        Ok(tail)
    }

    fn try_parse_trailer(&self, tail: &[u8]) -> Result<String, Error> {
        let absence = || {
            self.executable_error(&format!(
                "the wrapper does not end with the line {TARGET_MARKER}<program>"
            ))
        };
        let content = tail.strip_suffix(b"\n").ok_or_else(absence)?;
        let line_start = content
            .iter()
            .rposition(|byte| *byte == b'\n')
            .map_or(0, |position| position + 1);
        let line = content.get(line_start..).ok_or_else(absence)?;
        let target_bytes = line
            .strip_prefix(TARGET_MARKER.as_bytes())
            .ok_or_else(absence)?;
        let target =
            core::str::from_utf8(target_bytes).map_err(|source| self.executable_error(&source))?;
        if !target.starts_with('/') {
            return Err(self.executable_error(&format!(
                "the program {target} of the wrapper is no absolute path"
            )));
        }
        Ok(target.to_owned())
    }
}

impl target_source::TargetSource for TargetSource {
    type Error = Error;

    fn try_read_target(&self) -> Result<String, Self::Error> {
        let tail = self.try_read_tail()?;
        self.try_parse_trailer(&tail)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::fs;
    use target_source::TargetSource as _;

    fn try_create_source(name: &str, content: &[u8]) -> Result<TargetSource, Error> {
        let process_identifier = std::process::id();
        let file_name = format!("cymenixos_target_source_{process_identifier}_{name}");
        let temporary_directory = std::env::temp_dir();
        let path = temporary_directory.join(file_name);
        let source = TargetSource::from(path);
        fs::write(&source.executable, content).map_err(|error| source.executable_error(&error))?;
        Ok(source)
    }

    #[test]
    fn the_last_line_of_the_wrapper_names_its_program() -> Result<(), Error> {
        let mut content = b"\x7fELF\0\x02\x01\n\xff\0binary".to_vec();
        content
            .extend_from_slice(b"\ncymenixos-wrapper-target /nix/store/a-hyprland/bin/Hyprland\n");
        let source = try_create_source("trailer", &content)?;

        let target = source.try_read_target();

        assert_eq!(target, Ok("/nix/store/a-hyprland/bin/Hyprland".to_owned()));
        Ok(())
    }

    #[test]
    fn the_program_is_read_from_the_tail_of_a_long_wrapper() -> Result<(), Error> {
        let mut content = vec![0u8; 65536];
        content.extend_from_slice(
            b"\ncymenixos-wrapper-target /nix/store/a-keyring/bin/gnome-keyring-daemon\n",
        );
        let source = try_create_source("long", &content)?;

        let target = source.try_read_target();

        assert_eq!(
            target,
            Ok("/nix/store/a-keyring/bin/gnome-keyring-daemon".to_owned())
        );
        Ok(())
    }

    #[test]
    fn a_wrapper_without_the_line_of_its_program_is_an_error() -> Result<(), Error> {
        let content = b"\x7fELF\0\x02\x01cymenixos-wrapper-target /nix/store/a-hyprland\0binary";
        let source = try_create_source("absence", content)?;

        let target = source.try_read_target();

        assert!(target.is_err());
        Ok(())
    }

    #[test]
    fn a_program_that_is_no_absolute_path_is_an_error() -> Result<(), Error> {
        let content = b"\x7fELF\ncymenixos-wrapper-target bin/Hyprland\n";
        let source = try_create_source("relative", content)?;

        let target = source.try_read_target();

        let description = target.map_err(|error| error.description);
        assert_eq!(
            description,
            Err("the program bin/Hyprland of the wrapper is no absolute path".to_owned())
        );
        Ok(())
    }
}
