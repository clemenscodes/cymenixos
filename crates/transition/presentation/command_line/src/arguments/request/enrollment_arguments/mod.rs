use clap::Args;
use transition_application::card_roll::NamedCard;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct EnrollmentArguments {
    #[arg(long)]
    pub salt: String,
    #[arg(long, default_value = "cymenixos")]
    pub relying_party: String,
    #[arg(long)]
    pub output: String,
    #[arg(long)]
    pub encrypted_passphrase: Option<String>,
    #[arg(long = "card", value_name = "NAME=FINGERPRINT")]
    pub cards: Vec<NamedCard>,
    #[arg(long)]
    pub partial_cards: bool,
    #[arg(long)]
    pub firmware_image: Option<String>,
}
