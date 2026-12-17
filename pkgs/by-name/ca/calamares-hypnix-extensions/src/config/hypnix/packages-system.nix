{ config, lib, pkgs, ... }:
{
  # Stable packages come from `<nixpkgs>`. The `nixos-unstable` channel is
  # subscribed in ./modules/channels.nix as `<nixos-unstable>`; packages from
  # it can be added with:
  #   let unstable = import <nixos-unstable> { config = config.nixpkgs.config; };
  #   in unstable.<package>
  environment.systemPackages = with pkgs; [
    # For a list of available packages,see: https://search.nixos.org/packages
    networkmanager
    wget
    clevis
    git
    gh
    kitty
    wl-clipboard
    gparted
    alp
    dig
    killall
    brightnessctl
    usbutils
    unzip
    pciutils
    (btop.override {
      cudaSupport = true; # NVIDIA: adds /run/opengl-driver/lib (NVML lib) to RPATH
      rocmSupport = true; # AMD:    adds librocm_smi64.so to RPATH
    })
  ];
}
