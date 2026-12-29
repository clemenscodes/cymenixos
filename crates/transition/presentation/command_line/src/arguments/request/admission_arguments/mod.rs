use clap::Args;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct AdmissionArguments {
    pub host: String,
    #[arg(long)]
    pub flake: String,
    #[arg(long, default_value_t = 22)]
    pub port: u16,
    #[arg(long, default_value = "root")]
    pub account: String,
    #[arg(long)]
    pub partial_cards: bool,
}
