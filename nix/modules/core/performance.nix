{ pkgs, ... }:

{
  # Ajustes de rendimiento al estilo CachyOS, sobre el kernel normal de nixpkgs.

  # Swap comprimido en RAM (no hay swap en disco: swapDevices = [ ]).
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  # Valores recomendados para zram (los mismos que usa CachyOS).
  boot.kernel.sysctl = {
    "vm.swappiness" = 180;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.page-cluster" = 0;
  };

  # Planificador sched-ext en espacio de usuario; lavd prioriza interactividad y juegos.
  # Cambiar en caliente: `scxctl switch -s bpfland` / `scxctl stop`.
  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_lavd";
      default_mode = "Auto";
    };
  };

  # Prioridades automáticas de procesos con las reglas de CachyOS.
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };

  # Feral GameMode: en Steam, opciones de lanzamiento `gamemoderun %command%`.
  programs.gamemode.enable = true;
}
