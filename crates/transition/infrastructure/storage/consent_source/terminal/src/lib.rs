mod error;
mod reply;

use std::io::BufRead;
use std::io::IsTerminal;
use std::io::Write;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::consent_source;
use transition_application::storage::layer::consent::Consent;
use transition_application::storage::loss::Loss;
use transition_application::storage::report::storage_report::StorageReport;

pub use error::Error;
use reply::Reply;

const CONFIRMATION_WORD: &str = "yes";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ConsentSource;

impl From<()> for ConsentSource {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for ConsentSource {
    type Layer = InfrastructureLayer;
}

impl Adapter for ConsentSource {}

impl Port for ConsentSource {}

impl DrivenPort for ConsentSource {}

fn try_request_reply(prompt: &str) -> Result<Option<Reply>, Error> {
    let standard_input = std::io::stdin();
    if !standard_input.is_terminal() {
        return Ok(None);
    }
    let mut standard_error = std::io::stderr().lock();
    standard_error
        .write_all(prompt.as_bytes())
        .and_then(|()| standard_error.flush())
        .map_err(|source| Error::Prompt {
            description: source.to_string(),
        })?;
    let mut line = String::new();
    standard_input
        .lock()
        .read_line(&mut line)
        .map_err(|source| Error::Reply {
            description: source.to_string(),
        })?;
    Ok(Some(Reply::from(line)))
}

fn try_request_consent_line(prompt: &str, expectation: &str) -> Result<Consent, Error> {
    match try_request_reply(prompt)? {
        Some(reply) => Ok(reply.consent(expectation)),
        None => Ok(Consent::Refusal),
    }
}

impl consent_source::ConsentSource for ConsentSource {
    type Error = Error;

    fn try_request_consent(&self, loss: &Loss) -> Result<Consent, Self::Error> {
        let serial = loss.serial().text();
        let prompt = format!("cymenixos: type the serial {serial} to overwrite it: ");
        try_request_consent_line(&prompt, serial)
    }

    fn try_request_confirmation(
        &self,
        _storage_report: &StorageReport,
    ) -> Result<Consent, Self::Error> {
        let prompt = format!("cymenixos: type {CONFIRMATION_WORD} to migrate: ");
        try_request_consent_line(&prompt, CONFIRMATION_WORD)
    }
}
