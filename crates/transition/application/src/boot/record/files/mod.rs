pub mod parts;

use parts::FilesParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Files {
    directory: String,
    mount_point: String,
    retention: Option<usize>,
    growths: Vec<String>,
}

impl From<FilesParts> for Files {
    fn from(parts: FilesParts) -> Self {
        let FilesParts {
            directory,
            mount_point,
            retention,
            growths,
        } = parts;
        Self {
            directory,
            mount_point,
            retention,
            growths,
        }
    }
}

impl Files {
    #[must_use]
    pub fn directory(&self) -> &str {
        &self.directory
    }

    #[must_use]
    pub fn mount_point(&self) -> &str {
        &self.mount_point
    }

    #[must_use]
    pub fn maybe_retention(&self) -> Option<usize> {
        self.retention
    }

    #[must_use]
    pub fn growths(&self) -> &[String] {
        &self.growths
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_boot_files_retain_their_directory_and_the_mount_point_of_their_volume() {
        let parts = FilesParts {
            directory: "/boot/cymenixos".to_owned(),
            mount_point: "/boot".to_owned(),
            retention: Some(2),
            growths: vec!["/nix/store/a-lvm/bin/lvm-growth".to_owned()],
        };

        let files = Files::from(parts);

        assert_eq!(files.directory(), "/boot/cymenixos");
        assert_eq!(files.mount_point(), "/boot");
        assert_eq!(files.maybe_retention(), Some(2));
        assert_eq!(files.growths(), ["/nix/store/a-lvm/bin/lvm-growth"]);
    }
}
