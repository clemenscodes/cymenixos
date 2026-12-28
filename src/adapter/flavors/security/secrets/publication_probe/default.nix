{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    map
    stringLength
    substring
    ;
  inherit (cymenixos.linux.paths) secrets;
  secrets_directory = secrets.directory;
  prefix = "${secrets_directory}/";
  relative_path = path: substring (stringLength prefix) (stringLength path) path;
  key_directory = "/run/cymenixos/secrets";
  generation_root = "/run/cymenixos/secret_generations";
  probe =
    {
      owner,
      published_paths,
      private_directories,
    }:
    let
      link_line =
        path: "${path} ${generation_root}/${owner}/current/${relative_path path}";
      private_line =
        directory:
        let
          account = baseNameOf directory;
        in
        "${secrets_directory}/${directory} ${account}";
      link_lines = concatStringsSep "\n" (map link_line published_paths) + "\n";
      private_lines =
        concatStringsSep "\n" (map private_line private_directories) + "\n";
    in
    cymenixos.linux.probe {
      name = "secret_publication_${owner}";
      expectation = "secrets of ${owner} written as links into their generation";
      text = ''
        if [ -L ${secrets_directory} ] || [ ! -d ${secrets_directory} ]; then
          echo "probe: ${secrets_directory} is no directory of links"
          exit 1
        fi
        while read -r secret_path target; do
          if [ -n "$secret_path" ] && [ "$(readlink "$secret_path")" != "$target" ]; then
            echo "probe: $secret_path links to $(readlink "$secret_path"), not to $target"
            exit 1
          fi
        done <<'LINKS'
        ${link_lines}LINKS
        while read -r private_directory account; do
          if [ -n "$private_directory" ]; then
            record=$(stat --format "%U %a" "$private_directory")
            if [ "$record" != "$account 700" ]; then
              echo "probe: $private_directory is $record"
              exit 1
            fi
          fi
        done <<'DIRECTORIES'
        ${private_lines}DIRECTORIES
        if [ -e ${key_directory} ]; then
          echo "probe: the keys of the secrets stayed in memory after the start"
          exit 1
        fi
        for home in /home/*; do
          if [ -e "$home/.config/sops/age" ]; then
            echo "probe: $home/.config/sops/age exists, though no key of age decrypts a secret"
            exit 1
          fi
        done
      '';
    };
in
cymenixos.family { inherit probe; }
