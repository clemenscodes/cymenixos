{
  findutils,
  python3Packages,
  source,
  stdenvNoCC,
  writeText,
  writers,
}:
let
  inherit (builtins) concatStringsSep readFile;
  inherit (python3Packages) tree-sitter tree-sitter-grammars;
  libraries = [
    tree-sitter
    tree-sitter-grammars.tree-sitter-bash
    tree-sitter-grammars.tree-sitter-nix
    tree-sitter-grammars.tree-sitter-rust
  ];
  comment_search = writers.writePython3Bin "comment-search" {
    inherit libraries;
  } (readFile ./comment_search.py);
  sample = name: text: "${writeText name text}";
  sample_list = samples: concatStringsSep " " samples;
  comment_samples = sample_list [
    (sample "trailing.nix" "{ a = 1; } # a trailing comment\n")
    (sample "block.nix" "{ a = /* a block comment */ 1; }\n")
    (sample "script.nix" "''\n  # a comment of a script\n''\n")
    (sample "trailing.rs" "fn main() {} // a trailing comment\n")
    (sample "block.rs" "fn main() { /* a block comment */ }\n")
    (sample "documentation.rs" "/// a comment of documentation\nfn main() {}\n")
    (sample "trailing.sh" "echo text # a trailing comment\n")
  ];
  code_samples = sample_list [
    (sample "string.nix" "{ a = \"# a text\"; b = \"/* a text */\"; }\n")
    (sample "string.rs" "fn main() { let a = \"// a text\"; }\n")
    (sample "character.rs" "fn main() { let a = '/'; let b = r#\"/* a\"#; }\n")
    (sample "string.sh" "#!/bin/sh\necho \"# a text\" \"\${#}\"\n")
  ];
  refusal_start = "the lines above are comments, and";
  code_refusal = "${refusal_start} code contains no comments.";
in
stdenvNoCC.mkDerivation {
  name = "comment";
  src = source;
  nativeBuildInputs = [
    comment_search
    findutils
  ];
  buildPhase = ''
    for comment_sample in ${comment_samples}; do
      echo "[COMMENT] the sample $comment_sample is refused:"
      if comment-search "$comment_sample"; then
        echo "[COMMENT] the search misses the comment of $comment_sample."
        exit 1
      fi
    done
    for code_sample in ${code_samples}; do
      if ! comment-search "$code_sample"; then
        echo "[COMMENT] the search refuses $code_sample, which has no comment."
        exit 1
      fi
    done
    if ! find . -type f \( -name '*.nix' -or -name '*.sh' -or -name '*.rs' \) \
      -not -path '*/foreign_code/*' -exec comment-search {} +; then
      echo "[COMMENT] ${code_refusal}"
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
