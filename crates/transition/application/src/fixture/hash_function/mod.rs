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
}
