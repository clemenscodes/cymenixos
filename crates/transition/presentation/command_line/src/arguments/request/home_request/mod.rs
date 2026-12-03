use clap::Subcommand;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Subcommand)]
pub enum HomeRequest {
    Activate { home_generation: String },
    Switch { store_path: String },
    RollBack,
}
