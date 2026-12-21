{ config, pkgs, lib, ... }:

let
  cfg = config.services.pam.alp;

  alpAuthLine = ''
    # https://github.com/gernotfeichter/alp
    auth sufficient pam_exec.so stdout /run/wrappers/bin/alp auth
  '';
in
{
  options.services.pam.alp = {
    enable = lib.mkEnableOption "Alp PAM configuration";

    keyFile = lib.mkOption {
      type = lib.types.str;
      description = ''
        Absolute path to a local file containing the secret key.
        This file must not be in the Nix store and must be readable at activation time.
        Keep it root-only; its content is copied into /etc/alp/alp.yaml as root:alp 0640.
      '';
    };

    targets = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "_gateway:7654" ];
      description = "List of targets (IP:Port or Hostname:Port) for Alp.";
    };

    enableSudo = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable alp for the sudo command.";
    };

    enableLogin = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable alp for the login command.";
    };

    enableSddm = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable alp for sddm (display manager).";
    };

    enableDuxGreeter = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable alp for dux-greeter (formerly dms-greeter).";
    };

    enableGreetd = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable alp for greetd.";
    };
  };

  config = lib.mkIf cfg.enable {
    # The setgid wrapper needs to traverse /etc/alp and read alp.yaml, but
    # ordinary users must not be able to do either directly.
    users.groups.alp = { };

    systemd.tmpfiles.rules = [
      "d /etc/alp 0750 root alp -"
    ];

    # Write the config atomically so a reader never sees a partial secret and
    # no delete/recreate window exists. root:alp 0640 is enforced explicitly.
    system.activationScripts.alpConfig = {
      deps = [ "stdio" "groups" ];
      text = ''
        set -eu

        if [ -L /etc/alp ]; then
          echo "Refusing to use symlink /etc/alp for alp config" >&2
          exit 1
        fi

        mkdir -p /etc/alp
        chown root:alp /etc/alp
        chmod 0750 /etc/alp

        if [ -f "${cfg.keyFile}" ]; then
          SECRET_KEY=$(cat "${cfg.keyFile}")

          tmp=$(mktemp /etc/alp/.alp.yaml.XXXXXX)
          trap 'rm -f "$tmp"' EXIT
          chmod 0640 "$tmp"
          chown root:alp "$tmp"
          cat > "$tmp" <<EOF
        ---
        key: "$SECRET_KEY"
        targets:
        ${lib.concatMapStringsSep "\n" (t: "  - ${t}") cfg.targets}
        EOF
          mv -f "$tmp" /etc/alp/alp.yaml
        else
          echo "Warning: alp keyFile ${cfg.keyFile} not found. alp.yaml not generated." >&2
        fi
      '';
    };

    # Nix store files cannot carry setgid bits. The wrapper is root:alp,
    # setgid (never setuid root) and executable by PAM services. It confers
    # egid alp only for the hardened auth flow.
    security.wrappers.alp = {
      source = "${pkgs.alp}/bin/alp";
      owner = "root";
      group = "alp";
      setuid = false;
      setgid = true;
      permissions = "u+rx,g+x,o+x";
    };

    security.pam.services = {
      sudo.text = lib.mkIf cfg.enableSudo (lib.mkDefault (lib.mkBefore alpAuthLine));
      login.text = lib.mkIf cfg.enableLogin (lib.mkDefault (lib.mkBefore alpAuthLine));
      sddm.text = lib.mkIf cfg.enableSddm (lib.mkDefault (lib.mkBefore alpAuthLine));
      "dux-greeter".text = lib.mkIf cfg.enableDuxGreeter (lib.mkDefault (lib.mkBefore alpAuthLine));
      greetd.text = lib.mkIf cfg.enableGreetd (lib.mkDefault (lib.mkBefore alpAuthLine));
    };

    environment.systemPackages = [ pkgs.alp ];
  };
}
