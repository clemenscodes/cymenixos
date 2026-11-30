use core::convert::Infallible;

use wrapper_core_handoff::invocation::Invocation;

pub trait ProcessReplacement {
    type Error: core::error::Error;

    fn try_replace_process(&self, invocation: &Invocation) -> Result<Infallible, Self::Error>;
}
