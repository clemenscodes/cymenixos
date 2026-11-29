use core::convert::Infallible;

use crate::command::Command;

pub trait ProcessReplacement {
    type Error: core::error::Error;

    fn try_replace_process(&self, command: &Command) -> Result<Infallible, Self::Error>;
}
