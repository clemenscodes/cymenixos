pub mod extraction_request;

use extraction_request::ExtractionRequest;

pub trait SecretExtraction {
    type Error: core::error::Error;

    fn try_extract_secret(&self, request: &ExtractionRequest) -> Result<Vec<u8>, Self::Error>;
}
