# hpynix config directory hierarchy

```yaml
/etc/nixos
  - hardware/default-machine-name
    - clevis-luks.nix # not enabled per default, allows unlocking the encrypted system partition without typing a password
    - configuration.nix # original NixOS main/root config file (e.g. loads hardware-confugration.nix)
    - hardware-configuration.nix # original NixOS hardware-confugration.nix
    - default.nix # hardware specific main/root -> This one loads all other configs
    - networking.nix # uses networkmanager per default for notworking, feel free to switch to different networking options.
    - nvidia.nix # Nvidia graphics card related settings. Details in the file.
  - configuration-machine-specific.nix # symlink to hardware/default-machine-name/default.nix (=default) or to another machine specific folder with same conventions (see below for details on that)
  - configuration.nix # main/root -> This one loads all other configs, incl. hypnix and original NixOS files
  - packages.nix # install packages for specific users or all users
  - hardware.nix # global variant of hardware-configuration.nix (see above)
```

## alp (setgid, no sudo)

`modules/alp.nix` configures alp without any sudoers rule. It creates a
dedicated `alp` system group and a setgid security wrapper at
`/run/wrappers/bin/alp`. The Nix store binary itself stays unprivileged and is
never setuid root.

PAM services call the wrapper directly:

```nix
auth sufficient pam_exec.so stdout /run/wrappers/bin/alp auth
```

The wrapper runs with egid `alp`, so non-root PAM consumers can read the
root-managed secret at `/etc/alp/alp.yaml`. That file is `root:alp 0640` in a
`root:alp 0750` directory; ordinary users cannot read it directly.

`alp init` and every other mutating command require real root (uid and euid
0). Non-root invocations are restricted to the fixed auth flow and ignore
caller-controlled config paths, targets, keys, mock-success and PBKDF2
overrides. The config is always `/etc/alp/alp.yaml`, and init writes it
atomically without printing the key.

To enable alp for a machine, set `services.pam.alp.enable = true` in the
machine-specific config and point `keyFile` at a root-only local secret file.
