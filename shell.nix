let
  pkgs = import (builtins.fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/4d32be5ef474bfdd57d7074c70e61e1f029b62af.tar.gz";
    sha256 = "sha256-VOpY2+ZkjM73wWLzA8h/wH6K6oCNd0xkPz/pTEQ4uPE=";
  }) { config = {}; overlays = []; };
in pkgs.mkShellNoCC {
  packages = with pkgs; [ godot python3 curl ];
  shellHook = ''
    racer-play() { bash tools/lab.sh play; }
    racer-test() { bash tools/lab.sh test; }
    racer-build-all() { bash tools/lab.sh build; }
  '';
}
