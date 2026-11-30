use wrapper_core_handoff::session_variable::SessionVariable;

use crate::fixture::error::FixtureError;
use crate::port::session_source::SessionSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct SessionSourceFixture {
    maybe_variables: Option<Vec<SessionVariable>>,
}

impl From<Option<Vec<SessionVariable>>> for SessionSourceFixture {
    fn from(maybe_variables: Option<Vec<SessionVariable>>) -> Self {
        Self { maybe_variables }
    }
}

impl SessionSource for SessionSourceFixture {
    type Error = FixtureError;

    fn try_read_session_variables(&self) -> Result<Vec<SessionVariable>, Self::Error> {
        self.maybe_variables
            .clone()
            .ok_or_else(|| FixtureError::from("/etc/environment is absent"))
    }
}
