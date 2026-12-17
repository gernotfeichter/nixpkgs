{ config, lib, pkgs, ... }:
{
  services.displayManager = {
    autoLogin = {
      enable = true;
      user = "${config.hypnix.standardUser}";
    };
    defaultSession = "hyprland";
    # Renamed from dms-greeter in NixOS 26.11.
    dux-greeter = {
      enable = true;
      compositor.name = "hyprland";
    };
  };
}
