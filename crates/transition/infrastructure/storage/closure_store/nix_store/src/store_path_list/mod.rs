#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct StorePathList {
    paths: Vec<String>,
}

impl From<&str> for StorePathList {
    fn from(text: &str) -> Self {
        let paths = text
            .lines()
            .map(str::trim)
            .filter(|line| !line.is_empty())
            .map(str::to_owned)
            .collect();
        Self { paths }
    }
}

impl StorePathList {
    pub fn paths(&self) -> &[String] {
        &self.paths
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_line_with_a_path_is_a_store_path() {
        let text = "/nix/store/a-glibc\n\n/nix/store/b-generation\n";

        let list = StorePathList::from(text);

        assert_eq!(
            list.paths(),
            ["/nix/store/a-glibc", "/nix/store/b-generation"]
        );
    }
}
