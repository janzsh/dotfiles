{ pkgs, ... }:

{
  # nixpkgs.config.allowUnfree ya está en true (core/nix-settings.nix), cubre steam.
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = false;
    localNetworkGameTransfers.openFirewall = true;

    # Compat tools declarativas (aparecen en Propiedades > Compatibilidad).
    # dwproton: fork de Proton de Dawn Winery con fixes para juegos concretos.
    extraCompatPackages = [ pkgs.dwproton-bin ];
  };

  # ProtonUp-Qt: descarga Proton-GE y otras compat tools para Steam/Heroic.
  environment.systemPackages = [ pkgs.protonup-qt ];
}
