use std::io::Read;

use sha2::Digest as _;
use sha2::Sha256;
use transition_application::port::hash_function;

const CHUNK_LENGTH: usize = 1 << 20;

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

    fn try_hash_reader(&self, reader: &mut dyn Read) -> std::io::Result<[u8; 32]> {
        let mut hasher = Sha256::new();
        let mut chunk = vec![0_u8; CHUNK_LENGTH];
        loop {
            let count = reader.read(&mut chunk)?;
            if count == 0 {
                return Ok(hasher.finalize().into());
            }
            hasher.update(chunk.get(..count).unwrap_or_default());
        }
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

    #[test]
    fn the_hash_of_a_reader_is_the_hash_of_its_bytes() -> std::io::Result<()> {
        let data = vec![7_u8; 3 * CHUNK_LENGTH + 11];

        let hash = HashFunction.try_hash_reader(&mut data.as_slice())?;

        assert_eq!(hash, HashFunction.hash(&data));
        Ok(())
    }
}
