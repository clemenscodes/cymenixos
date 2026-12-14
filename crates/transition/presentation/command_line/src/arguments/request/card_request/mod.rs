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
        #[arg(required = true)]
        encrypted_files: Vec<String>,
        #[arg(long, conflicts_with_all = ["identity", "output"])]
        place: Option<String>,
        #[arg(long)]
        identity: Option<String>,
        #[arg(long)]
        output: Vec<String>,
    },
    Split {
        document: String,
        directory: String,
        #[arg(long = "kind", required = true)]
        kinds: Vec<String>,
        #[arg(long = "recipient")]
        recipients: Vec<String>,
    },
    Recipients {
        #[arg(long)]
        place: Option<String>,
    },
}
