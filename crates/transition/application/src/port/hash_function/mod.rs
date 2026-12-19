use std::io::Read;

pub trait HashFunction {
    fn hash(&self, data: &[u8]) -> [u8; 32];

    fn try_hash_reader(&self, reader: &mut dyn Read) -> std::io::Result<[u8; 32]>;
}
