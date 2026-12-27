#!/usr/bin/env bash
# Stage only the lab: never import, migrate or export the user's working scenes.
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-play}
case $mode in play|test|build) ;; *) echo 'usage: bash tools/lab.sh play|test|build' >&2; exit 2;; esac
[[ $(godot --version) == 4.7.2.stable* ]] || { echo 'Use Godot 4.7.2 stable (nix-shell)' >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
stage=$work/game
mkdir -p "$stage/lab"
cp player_car.{gd,tscn} icon.svg "$stage/"
if [[ -f player_car.gd.uid ]]; then cp player_car.gd.uid "$stage/"; fi
cp lab/{drive,field,display}.gd lab/lab.tscn "$stage/lab/"
if [[ $mode == test ]]; then cp lab/test.gd "$stage/lab/"; fi
sed -e 's@res://main.tscn@res://lab/lab.tscn@' -e 's/config\/name="SimpleRacer"/config\/name="Simple Racer - Lab 03"/' -e 's/Forward Plus/GL Compatibility/' project.godot > "$stage/project.godot"
printf '\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n' >> "$stage/project.godot"
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
run() {
  godot --path "$stage" "$@" 2>&1 | tee "$work/log"
  if grep -Eq '^(SCRIPT )?ERROR:' "$work/log"; then exit 1; fi
}
run --headless --import
case $mode in
  play) godot --path "$stage" ;;
  test)
    run --headless --fixed-fps 60 --script lab/test.gd --quit-after 600
    grep -q '^Lab checks: 0 failures' "$work/log" ;;
  build)
    cache=${RACER_CACHE:-$HOME/.cache/simple-racer}
    mkdir -p "$cache"
    archive=$cache/4.7.2-stable.tpz
    sum=ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079
    if [[ ! -f $archive ]]; then
      curl --fail --location --retry 2 --output "$archive.part" https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz
      echo "$sum  $archive.part" | sha512sum -c -
      mv "$archive.part" "$archive"
    else
      echo "$sum  $archive" | sha512sum -c -
    fi
    python3 tools/templates.py "$archive" "$stage" "$XDG_DATA_HOME/godot/export_templates/4.7.2.stable"
    out="${RACER_OUT:-$PWD/.godot/lab-builds/03}"
    mkdir -p "$out"
    out=$(realpath "$out")
    run --headless --export-release Linux "$out/simple-racer-lab.x86_64"
    run --headless --export-release Windows "$out/simple-racer-lab.exe"
    echo "Lab builds: $out" ;;
esac
