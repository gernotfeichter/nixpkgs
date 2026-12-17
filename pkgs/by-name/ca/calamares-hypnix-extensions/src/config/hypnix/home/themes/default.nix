{ config, lib, pkgs, ... }:

{
  imports = [ 
    ./cava
  ];
  
  gtk = {
    enable = true;

    # GTK4 ignores the GTK3 theme and warns when one is configured.
    gtk4.theme = null;

    iconTheme = {
      name = "Yaru-magenta-dark";
      package = pkgs.yaru-theme;
    };

    theme = {
      name = "Tokyonight-Dark-B-LB";
      package = pkgs.tokyonight-gtk-theme;
    };

    cursorTheme = {
      name = "Bibata-Modern-Classic";
      package = pkgs.bibata-cursors;
    };
  };
}
