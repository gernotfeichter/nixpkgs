{ config, pkgs, ... }:
let
  home-manager = builtins.fetchTarball "https://github.com/nix-community/home-manager/archive/release-26.11.tar.gz";
in
{
  imports = [
    (import "${home-manager}/nixos")
  ];

  home-manager.useGlobalPkgs = true;

  home-manager.extraSpecialArgs = {
    isLiveCD = config.hypnix.isLiveCD;
    osConfig = config;
  };

  home-manager.users.${config.hypnix.standardUser} = import ./home.nix;
}
