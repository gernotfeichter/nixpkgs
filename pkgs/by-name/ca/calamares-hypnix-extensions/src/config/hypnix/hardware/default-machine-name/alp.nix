{ config, lib, pkgs, boot, ... }:
{
  imports = [
    ../../modules/alp.nix
  ];

  services.pam.alp = {
    enable = false;
    # Keep this file root-only outside the Nix store. The module copies its
    # content into /etc/alp/alp.yaml as root:alp 0640.
    keyFile = "/etc/nixos/hardware/default-machine-name/secrets/alp.key";
    targets = [ "_gateway:7654" ]; # when your android phone is your Hotspot and running alp pick this
    # targets = [ "10.0.0.195:7654" ]; # otherwise you must provide the IP of your android phone
  };
}
