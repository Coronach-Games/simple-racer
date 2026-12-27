# Simple Racer · Driving Lab 03

From `simple-racer/`, run `nix shell nixpkgs#devenv -c devenv shell` then `racer-play`. If devenv is installed, `devenv shell` suffices. Tested with devenv 2.4.0. The project locks its own package set independently of the host. `racer-test` exercises the analog controls, live presets, steering, slide cues and ramp takeoff/landing.

From this directory on x86-64 Linux, open `nix-shell` and run `racer-play` in a desktop session. `racer-test` runs the input and simulation checks headlessly. `racer-build-all` exports to `.godot/lab-builds/03/` (override with `RACER_OUT`). With Godot 4.7.2 stable already installed, the equivalents are `bash tools/lab.sh play`, `test`, and `build` respectively. The export step also needs Python 3, curl and sha512sum.

The shell pins nixpkgs. First export downloads the official ~1.28 GB Godot template archive to `~/.cache/simple-racer` and checks its pinned SHA-512 before extracting only the desktop templates. Set `RACER_CACHE` to change that location. No templates are installed globally. These are standalone generic x86-64 Linux and Windows binaries, not NixOS-patched executables. On NixOS use `racer-play` or run `godot --main-pack "$PWD/.godot/lab-builds/03/simple-racer-lab.x86_64"` from the shell.

The runner stages the original car scene and project settings in a temporary directory with the lab as main scene and the Compatibility renderer. It doesn't modify the existing race, lap logic, export presets or editor cache. Use `lab/lab.tscn` rather than the old main scene when inspecting the lab in Godot. No lap counter or finish line in this mode; it's free practice.

| Action | Pad (Xbox layout) | Keyboard |
|---|---|---|
| Accelerate / brake | RT / LT | W / S |
| Steer | Left stick | A / D |
| Reverse | A | Down arrow |
| Handbrake | X | Space |
| Reset to start | Y | R |
| Line up with ramp | D-pad up | J |
| Previous / next handling | LB / RB | Q / E |
| Local telemetry | View | T |

Start on Arcade. For the jump press D-pad up or J, then accelerate straight ahead. Once airborne you have no traction until landing. For a slide turn at speed and hold X/Space briefly. HANDBRAKE shows the input; SLIP indicates measured sideways travel (at least 8° and over 1 m/s). Release and unwind steering to recover. Drive the straight, brake at the orange markers, follow the bend to the right, then try the slalom. The turquoise circle beyond the slalom is for testing slip. Reset and try the same route with Road, Rally and Chaos. You can switch while moving; reset retains the selected tune. Telemetry is on-screen only.

## Family distribution

Inside `devenv shell`, run `racer-test && racer-build-all && racer-package` after changing the game. To zip the existing exports without rebuilding, use `racer-package` alone. It downloads checksum-pinned Godot notices on first use, verifies the packed binaries, and writes both ZIPs and `SHA256SUMS` under `.godot/lab-builds/03/share/` (or `$RACER_OUT/share/`). Nothing is uploaded. Share the Windows ZIP for Windows PCs and the Linux ZIP for Steam Deck. Each contains `PLAY-ME.txt` with controls and questions to answer by message. Keep private builds off public releases.

**Playtest:** Which is closest to the car you imagined? Where did it surprise you? Which one thing from a different preset would you bring over? Include device, controller, preset and maneuver. This is a handling test, not a vote on final art or track design.
