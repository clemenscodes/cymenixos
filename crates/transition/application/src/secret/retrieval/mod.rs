pub mod parts;

use crate::Error;
use crate::composition::Composition;
use crate::port::secret::extraction::SecretExtraction;
use crate::port::secret::extraction::extraction_request::ExtractionRequest;
use parts::SecretRetrievalParts;

pub struct SecretRetrieval<C: Composition> {
    secret_extraction: C::SecretExtraction,
}

impl<C: Composition> From<SecretRetrievalParts<C>> for SecretRetrieval<C> {
    fn from(parts: SecretRetrievalParts<C>) -> Self {
        let SecretRetrievalParts { secret_extraction } = parts;
        Self { secret_extraction }
    }
}

fn retrieval_error(description: &impl ToString) -> Error {
    Error::Secret {
        description: description.to_string(),
    }
}

impl<C: Composition> SecretRetrieval<C> {
    pub fn try_retrieve_secret(&self, request: &ExtractionRequest) -> Result<Vec<u8>, Error> {
        self.secret_extraction
            .try_extract_secret(request)
            .map_err(|error| retrieval_error(&error))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::secret::extraction::SecretExtractionFixture;

    #[test]
    fn a_retrieval_yields_the_secret_the_document_names() {
        let retrieval: SecretRetrieval<CompositionFixture> =
            SecretRetrieval::from(SecretRetrievalParts {
                secret_extraction: SecretExtractionFixture::with_secret("hash"),
            });
        let request = ExtractionRequest {
            document: "secrets.json".to_owned(),
            name: "password".to_owned(),
            key_file: "/run/cymenixos/secrets/key".to_owned(),
        };

        let secret = retrieval.try_retrieve_secret(&request);

        assert_eq!(secret, Ok(b"hash".to_vec()));
        assert_eq!(retrieval.secret_extraction.requests(), vec![request]);
    }
}
