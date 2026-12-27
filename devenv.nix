{ pkgs, config, ... }:
let
  lab = mode: ''
    exec ${pkgs.bash}/bin/bash "${config.devenv.root}/tools/lab.sh" ${mode}
  '';
in {
  packages = with pkgs; [ godot python3 curl coreutils gnused gnugrep ];
  scripts.racer-play.exec = lab "play";
  scripts.racer-test.exec = lab "test";
  scripts.racer-build-all.exec = lab "build";
  scripts.racer-package.exec = ''
    exec ${pkgs.python3}/bin/python3 "${config.devenv.root}/tools/package_lab.py"
  '';
  enterTest = "racer-test";
}
