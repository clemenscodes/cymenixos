pub mod capability_controller;
pub mod composition;
pub mod error;
pub mod loader;
pub mod process_replacement;
pub mod session_source;
pub mod target_source;

use std::ffi::OsString;

use wrapper_core_handoff::call::Call;
use wrapper_core_handoff::call::parts::CallParts;
use wrapper_core_handoff::capability_set::CapabilitySet;
use wrapper_core_handoff::session_variable::SessionVariable;
use wrapper_core_handoff::session_variable::parts::SessionVariableParts;

use crate::handoff::Handoff;
use crate::handoff::parts::HandoffParts;
use capability_controller::CapabilityControllerFixture;
use composition::CompositionFixture;
use loader::LoaderFixture;
use process_replacement::ProcessReplacementFixture;
use session_source::SessionSourceFixture;
use target_source::TargetSourceFixture;

pub fn variable_factory(name: &str, value: &str) -> SessionVariable {
    SessionVariable::from(SessionVariableParts {
        name: name.to_owned(),
        value: value.to_owned(),
    })
}

pub fn handoff_factory(
    maybe_target: Option<&str>,
    maybe_variables: Option<Vec<SessionVariable>>,
) -> Handoff<CompositionFixture> {
    let permitted_capabilities = CapabilitySet::from(1 << 23);
    let parts = HandoffParts {
        target_source: TargetSourceFixture::from(maybe_target),
        session_source: SessionSourceFixture::from(maybe_variables),
        loader: LoaderFixture,
        capability_controller: CapabilityControllerFixture::from(permitted_capabilities),
        process_replacement: ProcessReplacementFixture::default(),
    };
    Handoff::from(parts)
}

pub fn call_factory() -> Call {
    Call::from(CallParts {
        arguments: vec![OsString::from("Hyprland"), OsString::from("--verbose")],
        variable_names: vec![OsString::from("HOME"), OsString::from("XDG_DATA_DIRS")],
    })
}
