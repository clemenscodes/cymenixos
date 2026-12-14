{ packages }:
let
  inherit (builtins) readFile replaceStrings toJSON;
  inherit (packages) writeText;
  template = readFile ./foreign_code/reference.html;
  record_text = record: replaceStrings [ "</" ] [ "<\\/" ] (toJSON record);
  page_text =
    record: replaceStrings [ "@reference@" ] [ (record_text record) ] template;
  reference_page = record: writeText "reference.html" (page_text record);
in
reference_page
