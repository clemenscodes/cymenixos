use sha2::Digest as _;
use sha2::Sha256;
use transition_application::port::hash_function;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct HashFunction;

impl From<()> for HashFunction {
    fn from((): ()) -> Self {
        Self
    }
}

impl hash_function::HashFunction for HashFunction {
    fn hash(&self, data: &[u8]) -> [u8; 32] {
        Sha256::digest(data).into()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::port::hash_function::HashFunction as _;

    #[test]
    fn the_hash_of_abc_is_the_sha256_of_the_standard() {
        let data = b"abc";

        let hash = HashFunction.hash(data);

        assert_eq!(hash[..4], [0xba, 0x78, 0x16, 0xbf],);
    }
}
