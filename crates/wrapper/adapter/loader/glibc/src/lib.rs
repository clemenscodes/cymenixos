use wrapper_application::port::loader;

const DROPPED_VARIABLE_NAMES: [&str; 34] = [
    "GCONV_PATH",
    "GETCONF_DIR",
    "GLIBC_TUNABLES",
    "HOSTALIASES",
    "LD_AUDIT",
    "LD_BIND_NOT",
    "LD_BIND_NOW",
    "LD_DEBUG",
    "LD_DEBUG_OUTPUT",
    "LD_DYNAMIC_WEAK",
    "LD_LIBRARY_PATH",
    "LD_ORIGIN_PATH",
    "LD_PRELOAD",
    "LD_PROFILE",
    "LD_PROFILE_OUTPUT",
    "LD_SHOW_AUXV",
    "LD_VERBOSE",
    "LD_WARN",
    "LOCALDOMAIN",
    "LOCPATH",
    "MALLOC_ARENA_MAX",
    "MALLOC_ARENA_TEST",
    "MALLOC_MMAP_MAX_",
    "MALLOC_MMAP_THRESHOLD_",
    "MALLOC_PERTURB_",
    "MALLOC_TOP_PAD_",
    "MALLOC_TRACE",
    "MALLOC_TRIM_THRESHOLD_",
    "NIS_PATH",
    "NLSPATH",
    "RESOLV_HOST_CONF",
    "RES_OPTIONS",
    "TMPDIR",
    "TZDIR",
];

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Loader;

impl From<()> for Loader {
    fn from((): ()) -> Self {
        Self
    }
}

impl loader::Loader for Loader {
    fn dropped_variable_names(&self) -> Vec<String> {
        DROPPED_VARIABLE_NAMES.map(str::to_owned).to_vec()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use loader::Loader as _;

    #[test]
    fn the_loader_drops_the_search_path_of_libraries_and_the_directory_of_temporary_files() {
        let loader = Loader;

        let names = loader.dropped_variable_names();

        assert!(names.contains(&"LD_LIBRARY_PATH".to_owned()));
        assert!(names.contains(&"TMPDIR".to_owned()));
        assert!(!names.contains(&"PATH".to_owned()));
    }
}
