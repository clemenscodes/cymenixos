pub mod parts;

use parts::FilesParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Files {
    directory: String,
    mount_point: String,
}

impl From<FilesParts> for Files {
    fn from(parts: FilesParts) -> Self {
        let FilesParts {
            directory,
            mount_point,
        } = parts;
        Self {
            directory,
            mount_point,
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
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_boot_files_keep_their_directory_and_the_mount_point_of_their_volume() {
        let parts = FilesParts {
            directory: "/boot/cymenixos".to_owned(),
            mount_point: "/boot".to_owned(),
        };

        let files = Files::from(parts);

        assert_eq!(files.directory(), "/boot/cymenixos");
        assert_eq!(files.mount_point(), "/boot");
    }
}
