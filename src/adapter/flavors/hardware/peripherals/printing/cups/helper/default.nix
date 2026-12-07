{ cups-pk-helper }:
let
  substitution = ''
    substituteInPlace src/main.c \
      --replace-fail 'reset_timeout (&data);' "" \
      --replace-fail 'reset_timeout (data);' ""
  '';
  persistence =
    previous:
    let
      previous_patch = previous.postPatch or "";
    in
    {
      postPatch = previous_patch + "\n" + substitution;
    };
in
cups-pk-helper.overrideAttrs persistence
