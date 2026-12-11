use clap::Subcommand;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum CardRequest {
    Secret {
        #[arg(long)]
        relying_party: String,
        #[arg(long)]
        salt: String,
        #[arg(long)]
        creation: bool,
        #[arg(long)]
        collection: bool,
    },
    Credential {
        #[arg(long)]
        relying_party: String,
    },
    Decryption {
        encrypted_file: String,
        #[arg(long)]
        place: Option<String>,
    },
}
