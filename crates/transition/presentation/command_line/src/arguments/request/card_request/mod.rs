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
        location: Option<String>,
        #[arg(long)]
        identity: Option<String>,
        #[arg(long)]
        output: Vec<String>,
        #[arg(long)]
        purpose: Option<String>,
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
        location: Option<String>,
    },
    Sealing {
        relying_party: String,
        #[arg(long)]
        passphrase_source: String,
        #[arg(long)]
        passphrase_name: String,
        #[arg(long)]
        passphrase_decryption: String,
        #[arg(long)]
        salt: Option<String>,
        #[arg(long, requires = "firmware_measurement")]
        firmware_image: Option<String>,
        #[arg(long, requires = "firmware_image")]
        firmware_measurement: Option<String>,
    },
    Identity,
    Reseal {
        #[arg(required = true)]
        encrypted_files: Vec<String>,
        #[arg(long = "recipient", required = true)]
        recipients: Vec<String>,
    },
}
