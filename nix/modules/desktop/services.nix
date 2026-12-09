{ pkgs, ... }:

{
  # Servicios base de escritorio que antes habilitaba GNOME implícitamente
  # (sin arrastrar gnome-shell, ibus, speech-dispatcher, evolution, etc.).
  hardware.bluetooth.enable = true;             # BluetoothWidget (Quickshell)
  services.power-profiles-daemon.enable = true; # BatteryWidget (Quickshell)
  services.upower.enable = true;                # BatteryWidget (Quickshell)
  services.udisks2.enable = true;               # Montaje de discos / USB
  services.gvfs.enable = true;                  # Papelera, MTP, red en Nautilus
  programs.dconf.enable = true;                 # Preferencias GTK y portales
  services.speechd.enable = false;              # Evita speech-dispatcher/espeak (~53 MiB)

  # Apps y recursos referenciados en xdg.nix, NixMenu.qml y Pomodoro.qml.
  environment.systemPackages = with pkgs; [
    nautilus
    papers
    loupe
    adwaita-icon-theme
    sound-theme-freedesktop
  ];
}
