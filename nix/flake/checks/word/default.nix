{
  findutils,
  gawk,
  source,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  name = "word";
  src = source;
  nativeBuildInputs = [
    findutils
    gawk
  ];
  buildPhase = ''
    refused_forms=nix/flake/checks/word/refused_forms.txt
    find . -type f -not -path "./$refused_forms" -print0 | sort --zero-terminated > "$NIX_BUILD_TOP/text_files"
    if ! LC_ALL=C xargs --null awk -v refused_forms="$refused_forms" '
      BEGIN {
        while ((getline form_line < refused_forms) > 0) {
          form_count = split(form_line, form_list, " ")
          for (position = 1; position <= form_count; position += 1) {
            refusal[form_list[position]] = 1
            refusal_count += 1
          }
        }
        if (refusal_count == 0) {
          printf "[WORD] the list of refused words `%s` is missing or empty.\n", refused_forms
          exit 1
        }
      }
      {
        text = gensub(/([a-z0-9])([A-Z])/, "\\1 \\2", "g", $0)
        text = gensub(/([A-Z]+)([A-Z][a-z])/, "\\1 \\2", "g", text)
        word_count = split(tolower(text), word_list, /[^a-z]+/)
        for (position = 1; position <= word_count; position += 1) {
          if (word_list[position] in refusal) {
            printf "[WORD] %s:%d: `%s` is wrong in every technical text. State what the thing is and what it does.\n", FILENAME, FNR, word_list[position]
            finding_count += 1
          }
        }
      }
      END {
        if (finding_count > 0) {
          exit 1
        }
      }
    ' < "$NIX_BUILD_TOP/text_files"; then
      echo "[WORD] a file contains a word that is wrong in every technical text, as $refused_forms lists it."
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
