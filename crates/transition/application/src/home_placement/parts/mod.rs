use crate::composition::Composition;

pub struct HomePlacementParts<C: Composition> {
    pub file_system: C::FileSystem,
    pub record_reader: C::RecordReader,
}
