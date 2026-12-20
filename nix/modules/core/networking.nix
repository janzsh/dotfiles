{ ... }:

{
  networking.hostName = "onirical";
  networking.networkmanager.enable = true;
  networking.networkmanager.wifi.powersave = false;

  # docker y tailscale esperan a network-online.target, y graphical.target
  # (que uwsm espera antes de lanzar Hyprland) los espera a ellos. Sin
  # internet, nm-online agotaba sus 60 s por defecto antes de dejar entrar.
  systemd.services.NetworkManager-wait-online.environment.NM_ONLINE_TIMEOUT = "15";
}
