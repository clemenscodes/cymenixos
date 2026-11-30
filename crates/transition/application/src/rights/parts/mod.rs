use crate::composition::Composition;

pub struct RightsParts<C: Composition> {
    pub record_reader: C::RecordReader,
    pub state_store: C::StateStore,
}
