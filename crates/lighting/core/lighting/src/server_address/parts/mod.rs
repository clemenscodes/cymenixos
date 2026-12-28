use alloc::string::String;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ServerAddressParts {
    pub host: String,
    pub port: u16,
}
