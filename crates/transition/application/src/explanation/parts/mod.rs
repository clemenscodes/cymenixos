use crate::composition::Composition;

pub struct ExplanationParts<C: Composition> {
    pub state_store: C::StateStore,
    pub reference_source: C::ReferenceSource,
}
