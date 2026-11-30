use clap::Subcommand;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum Command {
    #[command(about = "Gives every device its look of illumination")]
    On,
    #[command(about = "Gives every device its look of darkness")]
    Off,
    #[command(about = "Switches the lighting to the look it does not show")]
    Toggle,
    #[command(about = "Shows the state of the lighting")]
    Status,
    #[command(about = "Sets the brightness, such as 50, or changes it, such as +25 or -25")]
    Brightness {
        #[arg(allow_hyphen_values = true)]
        adjustment: String,
    },
}
