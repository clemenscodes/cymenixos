use crate::Error;
use crate::port::program_runner::ProgramRunner;
use crate::storage::declaration::tool::Tool;

const SHELL: &str = "sh";
const DIGEST_LENGTH: usize = 64;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FirmwareImage {
    pub path: String,
    pub measurement: Tool,
}

fn image_error(path: &str, description: &impl ToString) -> Error {
    let cause = description.to_string();
    Error::Unlock {
        description: format!("firmware image {path}: {cause}"),
    }
}

impl FirmwareImage {
    pub fn try_measure<R: ProgramRunner>(&self, program_runner: &R) -> Result<String, Error> {
        let arguments = vec![self.measurement.text().to_owned(), self.path.clone()];
        let output = program_runner
            .try_read_program_output(SHELL, &arguments)
            .map_err(|error| image_error(&self.path, &error))?;
        let text = String::from_utf8(output).map_err(|error| image_error(&self.path, &error))?;
        maybe_firmware_digest(&text)
            .ok_or_else(|| image_error(&self.path, &"the measurement yields no digest of SHA-256"))
    }
}

#[must_use]
pub fn maybe_firmware_digest(text: &str) -> Option<String> {
    let digest = text.trim();
    let conformity = digest.len() == DIGEST_LENGTH
        && digest
            .chars()
            .all(|character| character.is_ascii_hexdigit() && !character.is_ascii_uppercase());
    conformity.then(|| digest.to_owned())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::program_runner::ProgramRunnerFixture;
    use crate::fixture::remote_host::FIRMWARE_DIGEST;

    fn image_factory() -> FirmwareImage {
        FirmwareImage {
            path: "/home/owner/image.rom".to_owned(),
            measurement: Tool::from("/nix/store/a-firmware-measurement"),
        }
    }

    #[test]
    fn an_image_is_measured_by_the_script_of_its_declaration() {
        let program_runner = ProgramRunnerFixture::default();
        let output = format!("{FIRMWARE_DIGEST}\n");
        program_runner.insert_output("sh", output.as_bytes());

        let outcome = image_factory().try_measure(&program_runner);

        assert_eq!(outcome, Ok(FIRMWARE_DIGEST.to_owned()));
        assert_eq!(
            program_runner.programs(),
            vec!["sh /nix/store/a-firmware-measurement /home/owner/image.rom".to_owned()]
        );
    }

    #[test]
    fn a_measurement_without_a_digest_is_an_error() {
        let program_runner = ProgramRunnerFixture::default();

        let outcome = image_factory().try_measure(&program_runner);

        assert!(outcome.is_err());
    }

    #[test]
    fn a_text_of_another_length_or_with_another_character_is_no_digest() {
        let long_text = format!("{FIRMWARE_DIGEST}0");
        let foreign_text = "g".repeat(DIGEST_LENGTH);

        assert_eq!(maybe_firmware_digest(&long_text), None);
        assert_eq!(maybe_firmware_digest(&foreign_text), None);
    }
}
