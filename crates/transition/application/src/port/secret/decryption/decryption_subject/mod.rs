#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DecryptionSubject<'request> {
    pub purpose: &'request str,
    pub encrypted_files: &'request [String],
}
