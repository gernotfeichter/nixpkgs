{ config, lib, pkgs, osConfig ? null, isLiveCD ? false, ... }:

let
  defaultXkb = {
    layout = "us";
    variant = "";
    options = "";
  };
  xkb =
    if osConfig == null then
      defaultXkb
    else
      let
        configured = osConfig.services.xserver.xkb or { };
        layout = configured.layout or "";
      in {
        layout = if layout == "" || layout == "custom" then "us" else layout;
        variant = configured.variant or "";
        options = configured.options or "";
      };
in
{
  home.packages = with pkgs; [
    waybar
  ];

  # Hyprland 0.57+ uses a Lua config (hyprland.lua) by default.
  # Remove any stale generated hyprlang config to avoid confusion.
  home.activation.removeHyprlandAutogenConf = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    conf="$HOME/.config/hypr/hyprland.conf"
    rm -f "$conf"
  '';

  wayland.windowManager.hyprland = {
    enable = true;
    systemd.enable = true;
    configType = "lua";
    extraConfig = ''
      -- Docu
      -- See https://wiki.hyprland.org/Configuring/ for options used in this file!

      -- Monitors
      hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
      hl.monitor({ output = "DP-5", mode = "1920x2160@59", position = "0x0", scale = 1 })
      hl.monitor({ output = "DP-4", mode = "1920x2160@59", position = "1920x0", scale = 1 })
      -- Audio-only HDMI output: disabling the monitor also drops its ELD, so
      -- the PipeWire/ALSA HDMI sink disappears. Mirroring keeps the connector
      -- active (and the audio sink alive) without adding a third screen.
      hl.monitor({ output = "HDMI-A-1", mode = "preferred", mirror = "DP-5" })

      -- Cursor
      hl.config({
        cursor = {
          no_hardware_cursors = true,
        },
      })

      -- Autostart
      hl.on("hyprland.start", function()
        hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")
        hl.exec_cmd("dunst")
        hl.exec_cmd("nm-applet --indicator")
        hl.exec_cmd("blueman-applet")
        hl.exec_cmd("hyprpaper")
        hl.exec_cmd("pkill waybar & sleep 0.5 && waybar")
        hl.exec_cmd("${pkgs.wlsunset}/bin/wlsunset -l 47.0 -L 15.4")
      end)

      -- Input config
      hl.config({
        input = {
          kb_layout = ${builtins.toJSON xkb.layout},
          kb_variant = ${builtins.toJSON xkb.variant},
          kb_options = ${builtins.toJSON xkb.options},
          follow_mouse = 1,
          touchpad = {
            natural_scroll = false,
          },
        },
      })

      -- hyprgrass touchscreen
      -- The old plugin.gestures.workspace_swipe key was for the unloaded
      -- gestures plugin; NixOS 26.11 / Hyprland 0.55 rejects it.
      hl.config({
        plugin = {
          touch_gestures = {
            hyprgrass_bind = {
              { ", edge:l:r, killactive" },
              { ", edge:d:u, fullscreenstate, 1" },
              { ", swipe:2:l, cyclenext" },
              { ", swipe:2:r, cyclenext, prev" },
            },
          },
        },
      })

      hl.config({
        general = {
          layout = "dwindle",
          gaps_in = 5,
          gaps_out = 20,
          border_size = 2,
          col = {
            active_border = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
          },
        },

        misc = {
          focus_on_activate = true,
          -- keep the fullscreen/maximized state when cycling focus (SUPER+TAB)
          on_focus_under_fullscreen = 1,
        },

        decoration = {
          rounding = 0,
        },

        animations = {
          enabled = true,
        },
      })

      hl.curve("ease", { type = "bezier", points = { {0.4, 0.02}, {0.21, 1} } })
      hl.animation({ leaf = "windows",    enabled = true, speed = 3.5, bezier = "ease", style = "slide" })
      hl.animation({ leaf = "windowsOut", enabled = true, speed = 3.5, bezier = "ease", style = "slide" })
      hl.animation({ leaf = "border",     enabled = true, speed = 6,   bezier = "default" })
      hl.animation({ leaf = "fade",       enabled = true, speed = 3,   bezier = "ease" })
      hl.animation({ leaf = "workspaces", enabled = true, speed = 3.5, bezier = "ease" })

      -- Window rules
      hl.window_rule({ name = "kitty-opacity",     match = { class = "^(kitty)$" },          opacity = 0.9 })
      hl.window_rule({ name = "pavucontrol",       match = { class = "^(pavucontrol)$" },    float = true })
      hl.window_rule({ name = "blueman-manager",   match = { class = "^(blueman-manager)$" }, float = true })
      hl.window_rule({ name = "mpv-float",         match = { class = "^(mpv)$" },            float = true, size = "934 525", center = true })
      hl.window_rule({ name = "emulator-ws2",      match = { class = "^(Emulator)$" },       workspace = 2 })

      -- Keybindings
      local mainMod = "SUPER"

      hl.bind(mainMod .. " + plus",       hl.dsp.window.fullscreen({ mode = "fullscreen" }))
      hl.bind(mainMod .. " + ALT + plus", hl.dsp.window.fullscreen_state({ internal = 0, client = 2 }))
      hl.bind(mainMod .. " + B",          hl.dsp.exec_cmd("killall -SIGUSR1 -r waybar"))
      hl.bind(mainMod .. " + minus",      hl.dsp.exec_cmd("hyprctl dispatch movetoworkspacesilent 10"))

      hl.bind(mainMod .. " + RETURN",     hl.dsp.exec_cmd("kitty"))
      hl.bind("F4",                       hl.dsp.window.close())
      hl.bind("ALT_L + F4",               hl.dsp.window.close())
      hl.bind(mainMod .. " + M",          hl.dsp.exit())
      hl.bind(mainMod .. " + F",          hl.dsp.window.float({ action = "toggle" }))
      -- Layouts must be set via hl.config with the Lua config parser;
      -- `hyprctl keyword general:layout` is no longer accepted.
      hl.bind(mainMod .. " + D",          function() hl.config({ general = { layout = "dwindle" } }) end)
      hl.bind(mainMod .. " + O",          function() hl.config({ general = { layout = "monocle" } }) end)
      hl.bind(mainMod .. " + SUPER_L",    hl.dsp.exec_cmd("rofi -show drun || pkill rofi"), { release = true })

      -- Switch keyboard layouts
      hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("hyprctl switchxkblayout teclado-gamer-husky-blizzard next"))

      hl.bind("Print", hl.dsp.exec_cmd([[
        mkdir -p "$HOME/Pictures/Screenshots" &&
        f="$HOME/Pictures/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png" &&
        grim -g "$(slurp)" "$f" &&
        wl-copy < "$f" &&
        dunstify -i "$f" "Screenshot saved & copied" "$f"
      ]]))
      hl.bind("SHIFT + Print", hl.dsp.exec_cmd([[
        mkdir -p "$HOME/Pictures/Screenshots" &&
        f="$HOME/Pictures/Screenshots/screenshot-$(date +%Y%m%d-%H%M%S).png" &&
        grim -g "$(slurp)" "$f" &&
        wl-copy < "$f" &&
        dunstify -i "$f" "Screenshot saved & copied" "$f"
      ]]))

      -- Functional keybinds
      hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("pamixer --default-source -t"))
      hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("light -U 20"))
      hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("light -A 20"))
      hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("pamixer -t"))
      hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("pamixer -d 5"))
      hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("pamixer -i 5"))
      hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"))
      hl.bind("XF86AudioPause",        hl.dsp.exec_cmd("playerctl play-pause"))
      hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"))
      hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"))
      hl.bind("XF86Close",             hl.dsp.window.close())

      -- Monocle ignores hl.dsp.window.cycle_next(); it needs the layout
      -- dispatcher instead. Also, the Lua option for reversing is `next = false`.
      local function cycle_window(next)
        local ws = hl.get_active_special_workspace() or hl.get_active_workspace()
        local layout = (ws and ws.tiled_layout) or hl.get_config("general:layout")
        if layout == "monocle" then
          hl.dispatch(hl.dsp.layout(next and "cyclenext" or "cycleprev"))
        else
          hl.dispatch(hl.dsp.window.cycle_next({ next = next }))
        end
      end

      hl.bind(mainMod .. " + Tab",         function() cycle_window(true) end)
      hl.bind(mainMod .. " + SHIFT + Tab", function() cycle_window(false) end)

      -- Move focus with mainMod + arrow keys
      hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
      hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
      hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
      hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

      -- Move windows with mainMod + ALT_L + arrow keys
      hl.bind(mainMod .. " + ALT + left",  hl.dsp.window.move({ direction = "left" }))
      hl.bind(mainMod .. " + ALT + right", hl.dsp.window.move({ direction = "right" }))
      hl.bind(mainMod .. " + ALT + up",    hl.dsp.window.move({ direction = "up" }))
      hl.bind(mainMod .. " + ALT + down",  hl.dsp.window.move({ direction = "down" }))

      -- Switch workspaces with mainMod + [0-9]
      for i = 1, 10 do
        local key = tostring(i % 10)
        hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
        hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
      end

      -- Scroll through existing workspaces with mainMod + scroll
      hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
      hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

      -- Move window to other monitor
      hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.exec_cmd("hyprctl dispatch movewindow mon:1"))
      hl.bind(mainMod .. " + SHIFT + right", hl.dsp.exec_cmd("hyprctl dispatch movewindow mon:0"))

      -- Move/resize windows with mainMod + LMB/RMB and dragging
      hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
      hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
      hl.bind("ALT + mouse:272",         hl.dsp.window.resize(), { mouse = true })

      -- Resize windows via keyboard. `hyprctl dispatch resizeactive ...` is
      -- legacy hyprlang syntax and is rejected by Hyprland's Lua dispatcher,
      -- so dispatch the Lua resize dispatcher with percentages derived from
      -- the active window's current size.
      local function resize_active(x_percent, y_percent)
        local window = hl.get_active_window()
        if not window then return end
        local size = window.size
        hl.dispatch(hl.dsp.window.resize({
          x = x_percent * size.x / 100,
          y = y_percent * size.y / 100,
          relative = true,
        }))
      end

      hl.bind(mainMod .. " + CTRL + left",  function() resize_active(-5, 0) end)
      hl.bind(mainMod .. " + CTRL + right", function() resize_active(5, 0) end)
      hl.bind(mainMod .. " + CTRL + up",    function() resize_active(0, -5) end)
      hl.bind(mainMod .. " + CTRL + down",  function() resize_active(0, 5) end)
      hl.bind(mainMod .. " + CTRL + plus",  hl.dsp.exec_cmd("hypr-mst-span"))
    '' + (lib.optionalString isLiveCD ''
      hl.on("hyprland.start", function()
        hl.exec_cmd("sudo -E calamares")
        hl.exec_cmd("hyprland-keyboard-sync")
      end)
    '');
  };

  home.file.".config/hypr/colors".text = ''
$background = rgba(1d192bee)
$foreground = rgba(c3dde7ee)

$color0 = rgba(1d192bee)
$color1 = rgba(465EA7ee)
$color2 = rgba(5A89B6ee)
$color3 = rgba(6296CAee)
$color4 = rgba(73B3D4ee)
$color5 = rgba(7BC7DDee)
$color6 = rgba(9CB4E3ee)
$color7 = rgba(c3dde7ee)
$color8 = rgba(889aa1ee)
$color9 = rgba(465EA7ee)
$color10 = rgba(5A89B6ee)
$color11 = rgba(6296CAee)
$color12 = rgba(73B3D4ee)
$color13 = rgba(7BC7DDee)
$color14 = rgba(9CB4E3ee)
$color15 = rgba(c3dde7ee)
  '';
}
