use std::io::Write as _;
use std::process::ExitCode;

use wrapper_application::handoff::Handoff;
use wrapper_application::handoff::parts::HandoffParts;
use wrapper_core_handoff::call::Call;
use wrapper_core_handoff::call::parts::CallParts;

use crate::composition::Composition;

pub struct Program {
    call: Call,
    handoff: Handoff<Composition>,
}

impl From<()> for Program {
    fn from((): ()) -> Self {
        let call_parts = CallParts {
            arguments: std::env::args_os().collect(),
            variable_names: std::env::vars_os().map(|(name, _)| name).collect(),
        };
        let call = Call::from(call_parts);
        let parts = HandoffParts {
            target_source: ().into(),
            session_source: ().into(),
            loader: ().into(),
            capability_controller: ().into(),
            process_replacement: ().into(),
        };
        let handoff = Handoff::from(parts);
        Self { call, handoff }
    }
}

impl Program {
    #[must_use]
    pub fn exit_code(&self) -> ExitCode {
        let Err(error) = self.handoff.try_hand_off(&self.call);
        writeln!(std::io::stderr(), "error: cymenixos wrapper: {error}").ok();
        ExitCode::FAILURE
    }
}
