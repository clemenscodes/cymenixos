pub trait HashFunction {
    fn hash(&self, data: &[u8]) -> [u8; 32];
}
