use clap::Subcommand;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum Request {
    Activate {
        entry: String,
    },
    Boot {
        generation: String,
    },
    Switch {
        generation: String,
    },
    RollBack,
    Place {
        home_generation: String,
        state_directory: String,
    },
    Rights {
        #[arg(required_unless_present = "resource", conflicts_with = "resource")]
        account: Option<String>,
        #[arg(long)]
        resource: Option<String>,
    },
}
