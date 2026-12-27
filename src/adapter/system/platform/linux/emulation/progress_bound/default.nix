{ runCommand }:
runCommand "progress-bound" { } ''
  cp ${./progress_bound.sh} progress_bound.sh
  source ./progress_bound.sh
  source ${./test.sh}
  cp progress_bound.sh "$out"
''
