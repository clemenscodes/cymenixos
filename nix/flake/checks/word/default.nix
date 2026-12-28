{
  findutils,
  gawk,
  source,
  stdenvNoCC,
}:
let
  exclusions = ''-not -path "./nix/flake/checks/word/*" -not -path "*/foreign_code/*"'';
  absence_report = ''"error: word: %s missing or empty\n"'';
  finding_format = ''"error: word: %s:%d: refused word `%s`\n"'';
  identifier_format = ''"error: word: %s:%d: identifier `%s` contains the refused word `%s`\n"'';
in
stdenvNoCC.mkDerivation {
  name = "word";
  src = source;
  nativeBuildInputs = [
    findutils
    gawk
  ];
  buildPhase = ''
    refused_forms=nix/flake/checks/word/refused_forms.txt
    refused_identifier_words=nix/flake/checks/word/refused_identifier_words.txt
    foreign_identifiers=nix/flake/checks/word/foreign_identifiers.txt
    find . -type f ${exclusions} -print0 \
      | sort --zero-terminated > "$NIX_BUILD_TOP/text_files"
    if ! LC_ALL=C xargs --null awk -v refused_forms="$refused_forms" \
      -v refused_identifier_words="$refused_identifier_words" \
      -v foreign_identifiers="$foreign_identifiers" '
      BEGIN {
        while ((getline form_line < refused_forms) > 0) {
          form_count = split(form_line, form_list, " ")
          for (position = 1; position <= form_count; position += 1) {
            refusal[form_list[position]] = 1
            refusal_count += 1
          }
        }
        if (refusal_count == 0) {
          printf ${absence_report}, refused_forms
          exit 1
        }
        while ((getline word_line < refused_identifier_words) > 0) {
          word_count = split(word_line, word_list, " ")
          for (position = 1; position <= word_count; position += 1) {
            identifier_refusal[word_list[position]] = 1
            identifier_refusal_count += 1
          }
        }
        if (identifier_refusal_count == 0) {
          printf ${absence_report}, refused_identifier_words
          exit 1
        }
        while ((getline foreign_line < foreign_identifiers) > 0) {
          foreign_count = split(foreign_line, foreign_list, " ")
          for (position = 1; position <= foreign_count; position += 1) {
            foreign[foreign_list[position]] = 1
          }
        }
      }
      BEGIN {
        word_pattern = "(written|given|at|of|over|wrote|number|found|one|other|later|say|speak|aim)"
        boundary = "([^[:alnum:]_]|$)"
        position_patterns[1] = "(^|[[:space:]({;[])" word_pattern "[[:space:]]*=([^=]|$)"
        position_patterns[2] = "(^|[^[:alnum:]_$])[.]" word_pattern boundary
        position_patterns[3] = "(^|[^[:alnum:]_])let[[:space:]]+" word_pattern boundary
        position_patterns[4] = "(let[[:space:]]+mut[[:space:]]+)" word_pattern boundary
        position_patterns[5] = "(^|[^[:alnum:]_])fn[[:space:]]+" word_pattern boundary
        position_patterns[6] = "(^|[[:space:]({,])" word_pattern "[[:space:]]*:[[:space:]]"
        inherit_pattern = "(^|[^[:alnum:]_])inherit[^;]*[^[:alnum:]_]"
        position_patterns[7] = inherit_pattern word_pattern "[[:space:];]"
        position_patterns[8] = "([$][{]?)" word_pattern boundary
        pattern_count = 8
      }
      FNR == 1 {
        test_context = 0
      }
      {
        text = ""
        name_count = split($0, name_list, /[^A-Za-z0-9_.=-]+/)
        for (position = 1; position <= name_count; position += 1) {
          name = gensub(/^[-.=]+|[-.=]+$/, "", "g", name_list[position])
          if (name in foreign) {
            continue
          }
          operand_count = split(name, operand_list, "=")
          for (operand = 1; operand <= operand_count; operand += 1) {
            if (!(operand_list[operand] in foreign)) {
              text = text " " operand_list[operand]
            }
          }
        }
        text = gensub(/([a-z0-9])([A-Z])/, "\\1 \\2", "g", text)
        text = gensub(/([A-Z]+)([A-Z][a-z])/, "\\1 \\2", "g", text)
        word_count = split(tolower(text), word_list, /[^a-z]+/)
        for (position = 1; position <= word_count; position += 1) {
          if (word_list[position] in refusal) {
            printf ${finding_format}, \
              FILENAME, FNR, word_list[position]
            finding_count += 1
          }
        }
      }
      {
        token_count = split($0, token_list, /[^A-Za-z0-9_]+/)
        for (position = 1; position <= token_count; position += 1) {
          token = token_list[position]
          compound = token ~ /_/ || token ~ /[a-z0-9][A-Z]/
          if (!compound || (token in foreign)) {
            continue
          }
          if (test_context && index($0, "fn " token) > 0) {
            continue
          }
          parts = gensub(/([a-z0-9])([A-Z])/, "\\1_\\2", "g", token)
          part_count = split(tolower(parts), part_list, /_+/)
          for (part = 1; part <= part_count; part += 1) {
            if (part_list[part] in identifier_refusal) {
              printf ${identifier_format}, \
                FILENAME, FNR, token, part_list[part]
              finding_count += 1
              break
            }
          }
        }
        if (FILENAME ~ /[.](nix|rs|sh)$/) {
          for (pattern = 1; pattern <= pattern_count; pattern += 1) {
            if (match($0, position_patterns[pattern], position_match)) {
              word = position_match[2]
              if (word == "of" && $0 ~ /(^|[^[:alnum:]_])dd[[:space:]]/) {
                continue
              }
              printf ${identifier_format}, FILENAME, FNR, word, word
              finding_count += 1
              break
            }
          }
        }
        if ($0 ~ /[^[:space:]]/) {
          test_context = index($0, "#[test]") > 0
        }
      }
      END {
        if (finding_count > 0) {
          exit 1
        }
      }
    ' < "$NIX_BUILD_TOP/text_files"; then
      exit 1
    fi
  '';
  installPhase = ''
    touch "$out"
  '';
}
