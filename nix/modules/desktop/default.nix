{ ... }:

{
  imports = [
    ./greetd.nix
    ./keyring.nix
    ./services.nix
    ./sway.nix
    ./hyprland.nix
    ./flatpak.nix
    ./polkit.nix
  ];
}
