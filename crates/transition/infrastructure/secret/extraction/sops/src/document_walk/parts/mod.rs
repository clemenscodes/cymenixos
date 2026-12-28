use crate::document_metadata::DocumentMetadata;

pub struct DocumentWalkParts<'walk> {
    pub key: &'walk [u8],
    pub metadata: &'walk DocumentMetadata,
    pub target: Vec<String>,
}
