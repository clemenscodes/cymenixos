#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub enum MachineRoot {
    #[default]
    Running,
    Directory {
        path: String,
    },
}

impl From<Option<String>> for MachineRoot {
    fn from(maybe_path: Option<String>) -> Self {
        match maybe_path {
            Some(path) => Self::Directory { path },
            None => Self::Running,
        }
    }
}

impl MachineRoot {
    #[must_use]
    pub fn location_path(&self, path: &str) -> String {
        match self {
            Self::Running => path.to_owned(),
            Self::Directory { path: root_path } => {
                let trimmed_root_path = root_path.trim_end_matches('/');
                format!("{trimmed_root_path}{path}")
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_running_root_writes_a_path_where_it_is() {
        let root = MachineRoot::Running;

        let path = root.location_path("/boot/grub/grub.cfg");

        assert_eq!(path, "/boot/grub/grub.cfg");
    }

    #[test]
    fn a_directory_root_writes_a_path_below_that_directory() {
        let maybe_path = Some("/mnt/".to_owned());
        let root = MachineRoot::from(maybe_path);

        let path = root.location_path("/boot/grub/grub.cfg");

        assert_eq!(path, "/mnt/boot/grub/grub.cfg");
    }

    #[test]
    fn no_directory_is_the_running_root() {
        let maybe_path = None;

        let root = MachineRoot::from(maybe_path);

        assert_eq!(root, MachineRoot::Running);
    }
}
