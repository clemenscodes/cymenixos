use std::process::ExitCode;

use lighting_application::Error;
use lighting_application::completion::Completion;
use lighting_application::lighting::Lighting;
use lighting_application::lighting::parts::LightingParts;
use lighting_application::outcome::Outcome;
use lighting_core_lighting::brightness_adjustment::BrightnessAdjustment;
use lighting_core_lighting::lighting_state::LightingState;

use crate::arguments::Arguments;
use crate::command::Command;
use crate::composition::Composition;
use crate::status_document::StatusDocument;

pub struct Program {
    lighting: Lighting<Composition>,
    command: Command,
}

impl From<Arguments> for Program {
    fn from(arguments: Arguments) -> Self {
        let configuration_path = arguments.configuration().clone();
        let parts = LightingParts {
            configuration_source: configuration_path.into(),
            state_store: ().into(),
            server: ().into(),
            pause: ().into(),
        };
        let lighting = Lighting::from(parts);
        let command = arguments.command().clone();
        Self { lighting, command }
    }
}

impl Program {
    #[must_use]
    pub fn exit_code(&self) -> ExitCode {
        let outcome = match &self.command {
            Command::On => self.lighting.try_switch_on(),
            Command::Off => self.lighting.try_switch_off(),
            Command::Toggle => self.lighting.try_toggle(),
            Command::Brightness { adjustment } => self.try_adjust(adjustment),
            Command::Status => {
                return match self.lighting.try_read_state() {
                    Ok(state) => Self::show_state(state),
                    Err(error) => Self::show_error(&error),
                };
            }
        };
        match outcome {
            Ok(outcome) => Self::show_outcome(&outcome),
            Err(error) => Self::show_error(&error),
        }
    }

    fn try_adjust(&self, adjustment_text: &str) -> Result<Outcome, Error> {
        let adjustment =
            BrightnessAdjustment::try_from(adjustment_text).map_err(|error| Error::Brightness {
                description: error.to_string(),
            })?;
        self.lighting.try_adjust_brightness(adjustment)
    }

    fn show_outcome(outcome: &Outcome) -> ExitCode {
        for finding in outcome.findings() {
            eprintln!("error: cymenixos lighting: {finding}");
        }
        let state_code = Self::show_state(*outcome.state());
        match outcome.completion() {
            Completion::Entirety => state_code,
            Completion::Omission => ExitCode::FAILURE,
        }
    }

    fn show_state(state: LightingState) -> ExitCode {
        let document = StatusDocument::from(&state);
        match serde_json::to_string(&document) {
            Ok(text) => {
                println!("{text}");
                ExitCode::SUCCESS
            }
            Err(error) => {
                eprintln!("error: cymenixos lighting: state not shown: {error}");
                ExitCode::FAILURE
            }
        }
    }

    fn show_error(error: &Error) -> ExitCode {
        eprintln!("error: cymenixos lighting: {error}");
        ExitCode::FAILURE
    }
}
