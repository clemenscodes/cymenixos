use crate::composition::Composition;

pub struct SecretRetrievalParts<C: Composition> {
    pub secret_extraction: C::SecretExtraction,
}
