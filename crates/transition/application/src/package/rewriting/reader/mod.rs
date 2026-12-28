use std::io::Read;

use crate::package::rewriting::ReferenceRewriting;

const CHUNK_LENGTH: usize = 1 << 20;

pub struct RewritingReader<'rewriting, Source: Read> {
    source: Source,
    rewriting: &'rewriting ReferenceRewriting,
    buffer: Vec<u8>,
    start: usize,
    ready_end: usize,
    is_source_ended: bool,
}

pub struct RewritingReaderParts<'rewriting, Source: Read> {
    pub source: Source,
    pub rewriting: &'rewriting ReferenceRewriting,
}

impl<'rewriting, Source: Read> From<RewritingReaderParts<'rewriting, Source>>
    for RewritingReader<'rewriting, Source>
{
    fn from(parts: RewritingReaderParts<'rewriting, Source>) -> Self {
        let RewritingReaderParts { source, rewriting } = parts;
        Self {
            source,
            rewriting,
            buffer: Vec::new(),
            start: 0,
            ready_end: 0,
            is_source_ended: false,
        }
    }
}

impl<Source: Read> RewritingReader<'_, Source> {
    fn try_fill(&mut self) -> std::io::Result<()> {
        self.buffer.drain(..self.start);
        self.start = 0;
        self.ready_end = 0;
        let mut chunk = vec![0_u8; CHUNK_LENGTH];
        while self.ready_end == 0 && !self.is_source_ended {
            let count = self.source.read(&mut chunk)?;
            self.is_source_ended = count == 0;
            self.buffer
                .extend_from_slice(chunk.get(..count).unwrap_or_default());
            let limit = if self.is_source_ended {
                self.buffer.len()
            } else {
                self.buffer
                    .len()
                    .saturating_sub(self.rewriting.reference_extent())
            };
            self.rewriting.rewrite_before(&mut self.buffer, limit);
            self.ready_end = limit;
        }
        Ok(())
    }
}

impl<Source: Read> Read for RewritingReader<'_, Source> {
    fn read(&mut self, output: &mut [u8]) -> std::io::Result<usize> {
        if self.start == self.ready_end {
            self.try_fill()?;
        }
        let ready = self
            .buffer
            .get(self.start..self.ready_end)
            .unwrap_or_default();
        let count = ready.len().min(output.len());
        if let (Some(target), Some(bytes)) = (output.get_mut(..count), ready.get(..count)) {
            target.copy_from_slice(bytes);
        }
        self.start += count;
        Ok(count)
    }
}

#[cfg(test)]
mod tests {
    use std::collections::BTreeMap;

    use super::*;
    use crate::package::rewriting::ReferenceRewritingParts;

    struct TrickleSource {
        data: Vec<u8>,
        position: usize,
        step: usize,
    }

    impl Read for TrickleSource {
        fn read(&mut self, output: &mut [u8]) -> std::io::Result<usize> {
            let remainder = self.data.get(self.position..).unwrap_or_default();
            let count = remainder.len().min(self.step).min(output.len());
            if let (Some(target), Some(bytes)) = (output.get_mut(..count), remainder.get(..count)) {
                target.copy_from_slice(bytes);
            }
            self.position += count;
            Ok(count)
        }
    }

    fn rewriting_factory() -> ReferenceRewriting {
        ReferenceRewriting::from(ReferenceRewritingParts {
            store_directory: "/nix/store/".to_owned(),
            hierarchy_directory: "/usr/lib///".to_owned(),
            replacements: BTreeMap::from([(
                "/nix/store/aaaa-bash-5.3".to_owned(),
                "/usr/lib///bbbb-bash-5.3".to_owned(),
            )]),
        })
    }

    #[test]
    fn a_reader_yields_the_bytes_the_whole_rewriting_yields_however_its_source_trickles()
    -> std::io::Result<()> {
        let rewriting = rewriting_factory();
        let mut data = vec![b'x'; 3 * CHUNK_LENGTH];
        for offset in [
            10,
            CHUNK_LENGTH - 5,
            2 * CHUNK_LENGTH - 300,
            3 * CHUNK_LENGTH - 30,
        ] {
            let reference = b"/nix/store/aaaa-bash-5.3/bin/bash";
            if let Some(span) = data.get_mut(offset..offset + reference.len()) {
                span.copy_from_slice(reference);
            }
        }
        let expectation = rewriting.rewritten_bytes(&data);
        let source = TrickleSource {
            data,
            position: 0,
            step: CHUNK_LENGTH / 3 + 7,
        };
        let mut reader = RewritingReader::from(RewritingReaderParts {
            source,
            rewriting: &rewriting,
        });
        let mut outcome = Vec::new();

        reader.read_to_end(&mut outcome)?;

        assert_eq!(outcome, expectation);
        Ok(())
    }
}
