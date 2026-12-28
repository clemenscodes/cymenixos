use crate::reader::Reader;

#[derive(Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RecordSource<'reader, 'bytes> {
    pub reader: &'reader mut Reader<'bytes>,
    pub version: u32,
}
