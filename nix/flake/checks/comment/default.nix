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
  capsule_grammar =
    grammar:
    grammar.overrideAttrs (previous: {
      postPatch = (previous.postPatch or "") + ''
        integer_text='PyLong_FromVoidPtr(\(.*\)());'
        capsule_text='PyCapsule_New(\1(), "tree_sitter.Language", NULL);'
        for binding in */binding.c; do
          sed "s/$integer_text/$capsule_text/" "$binding" > binding.c.new
          rm "$binding"
          mv binding.c.new "$binding"
          grep --quiet PyCapsule_New "$binding"
        done
      '';
    });
  libraries = [
    tree-sitter
    (capsule_grammar tree-sitter-grammars.tree-sitter-bash)
    (capsule_grammar tree-sitter-grammars.tree-sitter-nix)
    (capsule_grammar tree-sitter-grammars.tree-sitter-rust)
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
      if sample_findings=$(comment-search "$comment_sample"); then
        echo "error: comment: comment of $comment_sample missed"
        exit 1
      fi
    done
    for code_sample in ${code_samples}; do
      if ! comment-search "$code_sample"; then
        echo "error: comment: $code_sample refused without a comment"
        exit 1
      fi
    done
    if ! find . -type f \( -name '*.nix' -or -name '*.sh' -or -name '*.rs' \) \
      -not -path '*/foreign_code/*' -exec comment-search {} +; then
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
