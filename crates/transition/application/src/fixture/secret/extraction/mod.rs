use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::secret::extraction::SecretExtraction;
use crate::port::secret::extraction::extraction_request::ExtractionRequest;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct SecretExtractionFixture {
    secret: String,
    requests: RefCell<Vec<ExtractionRequest>>,
}

impl SecretExtractionFixture {
    pub fn with_secret(secret: &str) -> Self {
        Self {
            secret: secret.to_owned(),
            ..Self::default()
        }
    }

    pub fn requests(&self) -> Vec<ExtractionRequest> {
        self.requests.borrow().clone()
    }
}

impl SecretExtraction for SecretExtractionFixture {
    type Error = FixtureError;

    fn try_extract_secret(&self, request: &ExtractionRequest) -> Result<Vec<u8>, Self::Error> {
        self.requests.borrow_mut().push(request.clone());
        Ok(self.secret.clone().into_bytes())
    }
}
