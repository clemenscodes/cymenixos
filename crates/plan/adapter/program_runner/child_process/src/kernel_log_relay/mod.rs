pub mod parts;

use std::fs::OpenOptions;
use std::io;
use std::io::BufRead;
use std::io::Write;

use crate::error::Error;
use crate::error::parts::ErrorParts;
use parts::KernelLogRelayParts;

const KERNEL_LOG_PATH: &str = "/dev/kmsg";
const RECORD_BOUND: usize = 1024;
const INFORMATION_LEVEL: &str = "<6>";
const LINE_END: u8 = b'\n';
const NAME_END: &[u8] = b": ";
const NAME_PUNCTUATION: &[u8] = b"_.-";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct KernelLogRelay {
    program_name: String,
}

impl From<KernelLogRelayParts> for KernelLogRelay {
    fn from(parts: KernelLogRelayParts) -> Self {
        let KernelLogRelayParts { program_name } = parts;
        Self { program_name }
    }
}

fn count_name_bytes(text: &[u8]) -> usize {
    text.iter()
        .take_while(|byte| byte.is_ascii_alphanumeric() || NAME_PUNCTUATION.contains(byte))
        .count()
}

impl KernelLogRelay {
    fn relay_error(&self, description: &impl ToString) -> Error {
        let program = self.program_name.clone();
        let description = description.to_string();
        Error::from(ErrorParts {
            program,
            description,
        })
    }

    fn name_prefix(&self) -> Vec<u8> {
        let program_name = &self.program_name;
        let prefix = format!("{program_name}: ");
        prefix.into_bytes()
    }

    pub fn try_relay_standard_input(&self) -> Result<(), Error> {
        let kernel_log = OpenOptions::new()
            .write(true)
            .open(KERNEL_LOG_PATH)
            .map_err(|source| self.relay_error(&source))?;
        let standard_input = io::stdin().lock();
        self.try_relay_lines(standard_input, kernel_log)
    }

    fn try_relay_lines(
        &self,
        mut reader: impl BufRead,
        mut writer: impl Write,
    ) -> Result<(), Error> {
        let level = INFORMATION_LEVEL.as_bytes();
        let name_prefix = self.name_prefix();
        let record_prefix = [level, name_prefix.as_slice()].concat();
        let prefix_size = record_prefix.len();
        let piece_bound = RECORD_BOUND.saturating_sub(prefix_size + 1).max(1);
        let mut line = Vec::new();
        loop {
            line.clear();
            let line_size = reader
                .read_until(LINE_END, &mut line)
                .map_err(|source| self.relay_error(&source))?;
            if line_size == 0 {
                return Ok(());
            }
            let text = line.trim_ascii_end();
            let name_size = count_name_bytes(text);
            let name_rest = &text[name_size..];
            let prefix = if name_size > 0 && name_rest.starts_with(NAME_END) {
                level
            } else {
                record_prefix.as_slice()
            };
            for piece in text.chunks(piece_bound) {
                let mut record = prefix.to_vec();
                record.extend_from_slice(piece);
                record.push(LINE_END);
                writer
                    .write_all(&record)
                    .map_err(|source| self.relay_error(&source))?;
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use std::io::Cursor;
    use std::io::Write;

    use super::KernelLogRelay;
    use super::RECORD_BOUND;
    use super::parts::KernelLogRelayParts;

    #[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
    struct RecordWriter {
        records: Vec<Vec<u8>>,
    }

    impl Write for RecordWriter {
        fn write(&mut self, buffer: &[u8]) -> std::io::Result<usize> {
            let record = buffer.to_vec();
            self.records.push(record);
            Ok(buffer.len())
        }

        fn flush(&mut self) -> std::io::Result<()> {
            Ok(())
        }
    }

    fn relay() -> KernelLogRelay {
        let program_name = "gpg".to_owned();
        KernelLogRelay::from(KernelLogRelayParts { program_name })
    }

    #[test]
    fn every_line_becomes_one_record_at_the_level_info() {
        let relay = relay();
        let input = Cursor::new(b"first line\nsecond line\n".to_vec());
        let mut writer = RecordWriter::default();

        let outcome = relay.try_relay_lines(input, &mut writer);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            writer.records,
            vec![
                b"<6>gpg: first line\n".to_vec(),
                b"<6>gpg: second line\n".to_vec()
            ]
        );
    }

    #[test]
    fn a_line_that_names_its_program_keeps_that_name() {
        let relay = relay();
        let input = Cursor::new(b"gpg: checking the trustdb\n".to_vec());
        let mut writer = RecordWriter::default();

        let outcome = relay.try_relay_lines(input, &mut writer);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            writer.records,
            vec![b"<6>gpg: checking the trustdb\n".to_vec()]
        );
    }

    #[test]
    fn a_line_that_names_a_program_behind_a_wrapper_keeps_that_name() {
        let relay = relay();
        let input = Cursor::new(b"cymenixos: home placed\nsigning the boot files\n".to_vec());
        let mut writer = RecordWriter::default();

        let outcome = relay.try_relay_lines(input, &mut writer);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            writer.records,
            vec![
                b"<6>cymenixos: home placed\n".to_vec(),
                b"<6>gpg: signing the boot files\n".to_vec()
            ]
        );
    }

    #[test]
    fn empty_lines_vanish_and_a_last_line_without_end_remains() {
        let relay = relay();
        let input = Cursor::new(b"\n\r\nkept\r\n  \nlast".to_vec());
        let mut writer = RecordWriter::default();

        let outcome = relay.try_relay_lines(input, &mut writer);

        assert_eq!(outcome, Ok(()));
        assert_eq!(
            writer.records,
            vec![b"<6>gpg: kept\n".to_vec(), b"<6>gpg: last\n".to_vec()]
        );
    }

    #[test]
    fn a_long_line_becomes_records_within_the_bound_of_the_kernel() {
        let relay = relay();
        let line = vec![b'x'; 3000];
        let input = Cursor::new(line);
        let mut writer = RecordWriter::default();

        let outcome = relay.try_relay_lines(input, &mut writer);

        assert_eq!(outcome, Ok(()));
        let record_sizes: Vec<usize> = writer.records.iter().map(Vec::len).collect();
        assert!(record_sizes.iter().all(|size| *size <= RECORD_BOUND));
        let text_size: usize = record_sizes
            .iter()
            .map(|size| size - "<6>gpg: \n".len())
            .sum();
        assert_eq!(text_size, 3000);
    }
}
