use core::convert::Infallible;

use crate::invocation::Invocation;

pub trait ProcessReplacement {
    type Error: core::error::Error;

    fn try_replace_process(&self, invocation: &Invocation) -> Result<Infallible, Self::Error>;
}
