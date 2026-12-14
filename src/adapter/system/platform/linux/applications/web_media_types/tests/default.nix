{ platform }:
let
  inherit (builtins) elem;
  inherit (platform.applications) web_media_types;
in
[
  {
    name = "a browser opens the addresses of http and https and pages of HTML";
    outcome = {
      http = elem "x-scheme-handler/http" web_media_types;
      https = elem "x-scheme-handler/https" web_media_types;
      html = elem "text/html" web_media_types;
    };
    expectation = {
      http = true;
      https = true;
      html = true;
    };
  }
]
