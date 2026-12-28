use alloc::string::String;

use crate::color::Color;
use crate::conformity::Conformity;
use crate::controller::Controller;
use crate::mode::Mode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Check {
    ActiveMode { mode_name: String },
    Darkness { mode_name: String },
}

impl Check {
    #[must_use]
    pub fn conformity(&self, controller: &Controller) -> Conformity {
        let active_name = controller.maybe_active_mode().map(Mode::name);
        let mode_presence =
            |mode_name: &str| active_name.is_some_and(|name| name.eq_ignore_ascii_case(mode_name));
        let conformance = match self {
            Self::ActiveMode { mode_name } => mode_presence(mode_name),
            Self::Darkness { mode_name } => {
                let direct_mode = mode_name.eq_ignore_ascii_case("direct");
                let black_colors = controller
                    .led_colors()
                    .iter()
                    .all(|color| *color == Color::BLACK);
                mode_presence(mode_name) && (!direct_mode || black_colors)
            }
        };
        if conformance {
            Conformity::Conformance
        } else {
            Conformity::Deviation
        }
    }
}
