use clap::Args;
use transition_application::card::roll::NamedCard;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Args)]
pub struct EnrollmentArguments {
    #[arg(long)]
    pub salt: String,
    #[arg(long, default_value = "cymenixos")]
    pub relying_party: String,
    #[arg(long)]
    pub output: String,
    #[arg(long, requires_all = ["passphrase_name", "passphrase_decryption"])]
    pub passphrase_source: Option<String>,
    #[arg(long, requires = "passphrase_source")]
    pub passphrase_name: Option<String>,
    #[arg(long, requires = "passphrase_source")]
    pub passphrase_decryption: Option<String>,
    #[arg(long = "card", value_name = "NAME=FINGERPRINT")]
    pub cards: Vec<NamedCard>,
    #[arg(long)]
    pub partial_cards: bool,
    #[arg(long, requires = "firmware_measurement")]
    pub firmware_image: Option<String>,
    #[arg(long, requires = "firmware_image")]
    pub firmware_measurement: Option<String>,
}
