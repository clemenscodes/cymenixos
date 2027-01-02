{
  fetchFromGitHub,
  runCommand,
}: let
  source = fetchFromGitHub {
    owner = "obra";
    repo = "superpowers";
    rev = "896224c4b1879920ab573417e68fd51d2ccc9072";
    hash = "sha256-+lT2a/qq0SF4k0PgnEDKiuidVlZX2p0vEso4d/5T1os=";
  };
in {
  inherit source;
  skills = runCommand "superpowers-skills" {} ''
    cp -r ${source}/skills $out
    chmod -R u+w $out
    find $out -name '*.md' -exec sed -i 's/superpowers:\([a-z]\)/\1/g' {} +
  '';
  skillNames = [
    "brainstorming"
    "dispatching-parallel-agents"
    "executing-plans"
    "finishing-a-development-branch"
    "receiving-code-review"
    "requesting-code-review"
    "subagent-driven-development"
    "systematic-debugging"
    "test-driven-development"
    "using-git-worktrees"
    "verification-before-completion"
    "writing-plans"
    "writing-skills"
  ];
}
