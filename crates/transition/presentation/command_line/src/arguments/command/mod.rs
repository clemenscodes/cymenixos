use clap::Subcommand;

use crate::arguments::request::Request;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum Command {
    #[command(flatten)]
    Transition(Request),
    #[command(about = "Follows a plan of steps, then hands the process off")]
    Plan(plan_presentation_command_line::arguments::Arguments),
    #[command(
        about = "Switches the lighting of every server of a configuration on and off and dims it"
    )]
    Lighting(lighting_presentation_command_line::arguments::Arguments),
}
