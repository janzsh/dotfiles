{ pkgs, ... }:

{
  services.flatpak.enable = true;

  # Añade flathub una sola vez. No debe frenar el arranque: uwsm espera a
  # graphical.target antes de lanzar Hyprland, y ese target esperaba a este
  # servicio (que a su vez esperaba la red y descargaba sin límite de tiempo).
  # Sin internet o con internet inestable, el login se quedaba minutos colgado.
  systemd.services.flatpak-repo = {
    description = "Añadir el remoto flathub a flatpak";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "sysinit.target" ];
    # Sin DefaultDependencies, multi-user.target no se ordena después de este
    # servicio: arranca en segundo plano y nadie lo espera.
    unitConfig.DefaultDependencies = false;
    conflicts = [ "shutdown.target" ];
    before = [ "shutdown.target" ];
    path = [ pkgs.flatpak pkgs.coreutils pkgs.gnugrep ];
    serviceConfig = {
      Type = "oneshot";
      TimeoutStartSec = 90;
    };
    # --if-not-exists descarga el .flatpakrepo igualmente; comprobar antes
    # evita tocar la red en cada arranque.
    script = ''
      if flatpak remotes --system --columns=name | grep -qx flathub; then
        exit 0
      fi
      timeout 60 flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    '';
  };
}
