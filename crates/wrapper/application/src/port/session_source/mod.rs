use wrapper_core_handoff::session_variable::SessionVariable;

pub trait SessionSource {
    type Error: core::error::Error;

    fn try_read_session_variables(&self) -> Result<Vec<SessionVariable>, Self::Error>;
}
