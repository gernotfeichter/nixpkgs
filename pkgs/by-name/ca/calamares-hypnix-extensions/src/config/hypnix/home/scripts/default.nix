{ config, lib, pkgs, ... }:

let
  cava-internal = pkgs.writeShellScriptBin "cava-internal" ''
    cava -p ~/.config/cava/config1 | sed -u 's/;//g;s/0/▁/g;s/1/▂/g;s/2/▃/g;s/3/▄/g;s/4/▅/g;s/5/▆/g;s/6/▇/g;s/7/█/g;'
  '';
  cool-retro-term-zsh = pkgs.writeShellScriptBin "cool-retro-term-zsh" ''
    cool-retro-term -e zsh
  '';
  rofi1 = pkgs.writeShellScriptBin "rofi1" ''
    ~/.config/rofi/launchers/type-1/launcher.sh
  '';
  rofi2 = pkgs.writeShellScriptBin "rofi2" ''
    ~/.config/rofi/launchers/type-2/launcher.sh
  '';
  rofiWindow = pkgs.writeShellScriptBin "rofiWindow" ''
#!/usr/bin/env bash
## Run
rofi \
    -show drun \
    -theme "$HOME/.config/rofi/theme.rasi"
  '';
  hypr-mst-span = pkgs.writers.writePython3Bin "hypr-mst-span" {
    flakeIgnore = [ "E501" "E302" "E305" "W292" "W503" "W504" ];
  } ''
    import json
    import subprocess
    import sys


    def dispatch_lua(expr):
        # Since Hyprland 0.55 (Lua config), `hyprctl dispatch` takes a Lua
        # expression instead of the old hyprlang dispatcher arguments.
        return subprocess.run(
            ["hyprctl", "dispatch", expr],
            check=True,
            capture_output=True,
            text=True
        )


    def is_waybar_visible():
        try:
            out = subprocess.check_output(["hyprctl", "layers", "-j"], text=True)
            layers = json.loads(out)
            for mon, data in layers.items():
                for item in data.get("levels", {}).get("2", []):
                    if item.get("namespace") == "waybar":
                        return True
        except Exception as e:
            print("Error checking waybar layer:", e, file=sys.stderr)
        return False


    def hide_waybar():
        if is_waybar_visible():
            subprocess.run(["killall", "-SIGUSR2", "-r", "waybar"], capture_output=True)
            if is_waybar_visible():
                subprocess.run(["killall", "-SIGUSR1", "-r", "waybar"], capture_output=True)


    def show_waybar():
        if not is_waybar_visible():
            subprocess.run(["killall", "-SIGUSR1", "-r", "waybar"], capture_output=True)


    def main():
        try:
            out = subprocess.check_output(["hyprctl", "activewindow", "-j"], text=True)
            win = json.loads(out)
        except Exception as e:
            print("Error getting activewindow:", e, file=sys.stderr)
            return

        if not win or "address" not in win:
            return

        is_floating = win.get("floating", False)
        at = win.get("at", [0, 0])
        size = win.get("size", [0, 0])

        # Spanned across MST monitor: floating at (0, 0) and spanning 3840x2160
        is_spanned = (
            is_floating
            and abs(at[0]) <= 5
            and abs(at[1]) <= 5
            and size[0] >= 3800
            and size[1] >= 2100
        )

        if is_spanned:
            # Un-span: tile window, exit fakefullscreen, restore waybar.
            # Order matters: toggling the floating state resets the client
            # fullscreen state, so clear that afterwards.
            dispatch_lua('hl.dsp.window.float({ action = "disable" })')
            dispatch_lua('hl.dsp.window.fullscreen_state({ internal = 0, client = 0, action = "set" })')
            show_waybar()
        else:
            # Span across monitors:
            # 1. Hide waybar (not toggled)
            hide_waybar()

            # 2. Ensure the window is floating, then put it into
            #    fakefullscreen mode (internal 0, client 2). Floating first:
            #    changing the floating state resets the client fullscreen state.
            dispatch_lua('hl.dsp.window.float({ action = "enable" })')
            dispatch_lua('hl.dsp.window.fullscreen_state({ internal = 0, client = 2, action = "set" })')

            # 3. Span across both monitors
            dispatch_lua('hl.dsp.window.resize({ x = 3840, y = 2160, relative = false })')
            dispatch_lua('hl.dsp.window.move({ x = 0, y = 0, relative = false })')


    if __name__ == "__main__":
        main()
  '';
in
{
  home.packages = with pkgs; [
    cool-retro-term-zsh
    rofi1
    rofi2
    rofiWindow
    cava-internal
    hypr-mst-span
  ];
}
