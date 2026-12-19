use std::io::Read;

use crate::port::hash_function::HashFunction;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct HashFunctionFixture;

impl HashFunction for HashFunctionFixture {
    fn hash(&self, data: &[u8]) -> [u8; 32] {
        let mut hash = [0_u8; 32];
        for (index, byte) in data.iter().enumerate() {
            let position = index % hash.len();
            hash[position] = hash[position].rotate_left(3) ^ *byte;
        }
        hash
    }

    fn try_hash_reader(&self, reader: &mut dyn Read) -> std::io::Result<[u8; 32]> {
        let mut data = Vec::new();
        reader.read_to_end(&mut data)?;
        Ok(self.hash(&data))
    }
}
