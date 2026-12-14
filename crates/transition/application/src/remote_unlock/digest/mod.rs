use core::fmt::Write as _;

const ROUND_CONSTANTS: [u32; 64] = [
    0x428a_2f98,
    0x7137_4491,
    0xb5c0_fbcf,
    0xe9b5_dba5,
    0x3956_c25b,
    0x59f1_11f1,
    0x923f_82a4,
    0xab1c_5ed5,
    0xd807_aa98,
    0x1283_5b01,
    0x2431_85be,
    0x550c_7dc3,
    0x72be_5d74,
    0x80de_b1fe,
    0x9bdc_06a7,
    0xc19b_f174,
    0xe49b_69c1,
    0xefbe_4786,
    0x0fc1_9dc6,
    0x240c_a1cc,
    0x2de9_2c6f,
    0x4a74_84aa,
    0x5cb0_a9dc,
    0x76f9_88da,
    0x983e_5152,
    0xa831_c66d,
    0xb003_27c8,
    0xbf59_7fc7,
    0xc6e0_0bf3,
    0xd5a7_9147,
    0x06ca_6351,
    0x1429_2967,
    0x27b7_0a85,
    0x2e1b_2138,
    0x4d2c_6dfc,
    0x5338_0d13,
    0x650a_7354,
    0x766a_0abb,
    0x81c2_c92e,
    0x9272_2c85,
    0xa2bf_e8a1,
    0xa81a_664b,
    0xc24b_8b70,
    0xc76c_51a3,
    0xd192_e819,
    0xd699_0624,
    0xf40e_3585,
    0x106a_a070,
    0x19a4_c116,
    0x1e37_6c08,
    0x2748_774c,
    0x34b0_bcb5,
    0x391c_0cb3,
    0x4ed8_aa4a,
    0x5b9c_ca4f,
    0x682e_6ff3,
    0x748f_82ee,
    0x78a5_636f,
    0x84c8_7814,
    0x8cc7_0208,
    0x90be_fffa,
    0xa450_6ceb,
    0xbef9_a3f7,
    0xc671_78f2,
];

const INITIAL_STATE: [u32; 8] = [
    0x6a09_e667,
    0xbb67_ae85,
    0x3c6e_f372,
    0xa54f_f53a,
    0x510e_527f,
    0x9b05_688c,
    0x1f83_d9ab,
    0x5be0_cd19,
];

const BLOCK_LENGTH: usize = 64;

fn compress(state: &mut [u32; 8], block: &[u8]) {
    let mut schedule = [0_u32; 64];
    let (words, _) = block.as_chunks::<4>();
    for (index, word) in words.iter().enumerate() {
        schedule[index] = u32::from_be_bytes(*word);
    }
    for index in 16..64 {
        let earlier = schedule[index - 15];
        let recent_word = schedule[index - 2];
        let first_sigma = earlier.rotate_right(7) ^ earlier.rotate_right(18) ^ (earlier >> 3);
        let second_sigma =
            recent_word.rotate_right(17) ^ recent_word.rotate_right(19) ^ (recent_word >> 10);
        schedule[index] = schedule[index - 16]
            .wrapping_add(first_sigma)
            .wrapping_add(schedule[index - 7])
            .wrapping_add(second_sigma);
    }
    let mut working = *state;
    for (constant, word) in ROUND_CONSTANTS.iter().zip(schedule) {
        let [alpha, beta, gamma, delta, epsilon, zeta, eta, theta] = working;
        let upper_sigma =
            epsilon.rotate_right(6) ^ epsilon.rotate_right(11) ^ epsilon.rotate_right(25);
        let choice = (epsilon & zeta) ^ (!epsilon & eta);
        let first_sum = theta
            .wrapping_add(upper_sigma)
            .wrapping_add(choice)
            .wrapping_add(*constant)
            .wrapping_add(word);
        let lower_sigma = alpha.rotate_right(2) ^ alpha.rotate_right(13) ^ alpha.rotate_right(22);
        let majority = (alpha & beta) ^ (alpha & gamma) ^ (beta & gamma);
        let second_sum = lower_sigma.wrapping_add(majority);
        working = [
            first_sum.wrapping_add(second_sum),
            alpha,
            beta,
            gamma,
            delta.wrapping_add(first_sum),
            epsilon,
            zeta,
            eta,
        ];
    }
    for (value, addition) in state.iter_mut().zip(working) {
        *value = value.wrapping_add(addition);
    }
}

#[must_use]
pub fn digest_text(message: &[u8]) -> String {
    let mut padded = message.to_vec();
    let bit_length = u64::try_from(message.len())
        .unwrap_or(u64::MAX)
        .wrapping_mul(8);
    padded.push(0x80);
    while padded.len() % BLOCK_LENGTH != BLOCK_LENGTH - 8 {
        padded.push(0);
    }
    padded.extend_from_slice(&bit_length.to_be_bytes());
    let mut state = INITIAL_STATE;
    let (blocks, _) = padded.as_chunks::<BLOCK_LENGTH>();
    for block in blocks {
        compress(&mut state, block);
    }
    state.iter().fold(String::new(), |mut text, word| {
        write!(text, "{word:08x}").ok();
        text
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_digest_of_nothing_is_the_one_of_the_standard() {
        assert_eq!(
            digest_text(b""),
            "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
        );
    }

    #[test]
    fn the_digest_of_abc_is_the_one_of_the_standard() {
        assert_eq!(
            digest_text(b"abc"),
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        );
    }

    #[test]
    fn the_digest_of_two_blocks_is_the_one_of_the_standard() {
        let message = b"abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq";

        assert_eq!(
            digest_text(message),
            "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1"
        );
    }
}
