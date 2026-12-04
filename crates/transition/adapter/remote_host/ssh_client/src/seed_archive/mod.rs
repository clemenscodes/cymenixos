use transition_application::storage::secret_placement::SecretPlacement;

const SEED_DIRECTORY: &str = "layers/seed";
const DIRECTORY_MODE: u32 = 0o040_755;
const SECRET_MODE: u32 = 0o100_600;
const ARCHIVE_TRAILER: &str = "TRAILER!!!";

fn padding(length: usize) -> usize {
    (4 - length % 4) % 4
}

fn push_entry(archive: &mut Vec<u8>, inode: usize, name: &str, mode: u32, contents: &[u8]) {
    let name_size = name.len() + 1;
    let link_count = if mode == DIRECTORY_MODE { 2 } else { 1 };
    let content_size = contents.len();
    let header = format!(
        "070701{inode:08X}{mode:08X}{owner:08X}{group:08X}{link_count:08X}{time:08X}\
         {content_size:08X}{major:08X}{minor:08X}{device_major:08X}{device_minor:08X}\
         {name_size:08X}{checksum:08X}",
        owner = 0,
        group = 0,
        time = 0,
        major = 0,
        minor = 0,
        device_major = 0,
        device_minor = 0,
        checksum = 0
    );
    archive.extend_from_slice(header.as_bytes());
    archive.extend_from_slice(name.as_bytes());
    archive.push(0);
    archive.resize(archive.len() + padding(header.len() + name_size), 0);
    archive.extend_from_slice(contents);
    archive.resize(archive.len() + padding(content_size), 0);
}

fn directory_names(target: &str) -> Vec<String> {
    let mut names = Vec::new();
    let mut name = String::new();
    for part in SEED_DIRECTORY.split('/').chain(target.split('/')) {
        if part.is_empty() {
            continue;
        }
        if !name.is_empty() {
            name.push('/');
        }
        name.push_str(part);
        names.push(name.clone());
    }
    names.pop();
    names
}

pub fn archive(secrets: &[(SecretPlacement, Vec<u8>)]) -> Vec<u8> {
    let mut directories: Vec<String> = secrets
        .iter()
        .flat_map(|(secret, _)| directory_names(&secret.target))
        .collect();
    directories.sort_unstable();
    directories.dedup();
    let mut archive = Vec::new();
    let mut inode = 1;
    for directory in &directories {
        push_entry(&mut archive, inode, directory, DIRECTORY_MODE, &[]);
        inode += 1;
    }
    for (secret, contents) in secrets {
        let name = format!("{SEED_DIRECTORY}{}", secret.target);
        push_entry(&mut archive, inode, &name, SECRET_MODE, contents);
        inode += 1;
    }
    push_entry(&mut archive, 0, ARCHIVE_TRAILER, 0, &[]);
    archive
}

#[cfg(test)]
mod tests {
    use super::*;

    fn secret_factory() -> (SecretPlacement, Vec<u8>) {
        let placement = SecretPlacement {
            source: "host_key".to_owned(),
            target: "/etc/ssh/ssh_host_ed25519_key".to_owned(),
        };
        (placement, b"key".to_vec())
    }

    #[test]
    fn a_seed_names_every_directory_below_the_seed_before_its_file() {
        let archive = archive(&[secret_factory()]);
        let text = String::from_utf8_lossy(&archive);

        let names = [
            "layers\0",
            "layers/seed\0",
            "layers/seed/etc\0",
            "layers/seed/etc/ssh\0",
            "layers/seed/etc/ssh/ssh_host_ed25519_key\0",
        ];
        let positions: Vec<usize> = names.iter().filter_map(|name| text.find(name)).collect();
        assert_eq!(positions.len(), names.len());
        assert!(positions.windows(2).all(|pair| pair[0] < pair[1]));
    }

    #[test]
    fn every_entry_of_a_seed_starts_at_a_multiple_of_four_and_the_seed_ends_with_its_trailer() {
        let archive = archive(&[secret_factory()]);
        let text = String::from_utf8_lossy(&archive);

        assert!(
            text.match_indices("070701")
                .all(|(position, _)| position % 4 == 0)
        );
        assert!(text.contains("TRAILER!!!\0"));
        assert_eq!(archive.len() % 4, 0);
    }
}
