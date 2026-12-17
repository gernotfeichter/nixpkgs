{ config, lib, ... }:

let
  channelsFile = "/root/.nix-channels";
  stableLine = "${config.system.defaultChannel} nixos";
  unstableLine = "https://channels.nixos.org/nixos-unstable nixos-unstable";
in
{
  config = lib.mkIf config.nix.channel.enable {
    # Keep the stable `nixpkgs` channel as default and additionally expose
    # `<nixos-unstable>` for packages that are not in the stable release.
    nix.nixPath = [
      "nixpkgs=/nix/var/nix/profiles/per-user/root/channels/nixos"
      "nixos-unstable=/nix/var/nix/profiles/per-user/root/channels/nixos-unstable"
      "nixos-config=/etc/nixos/configuration.nix"
      "/nix/var/nix/profiles/per-user/root/channels"
    ];

    system.activationScripts.nixosChannels = lib.mkAfter ''
      channels=${lib.escapeShellArg channelsFile}
      if [ ! -s "$channels" ]; then
        printf '%s\n' ${lib.escapeShellArg stableLine} ${lib.escapeShellArg unstableLine} > "$channels"
      elif ! grep -q ' nixos-unstable$' "$channels"; then
        printf '%s\n' ${lib.escapeShellArg unstableLine} >> "$channels"
      fi
    '';
  };
}
