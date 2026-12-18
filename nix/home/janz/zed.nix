{ pkgs, ... }:

{
  # Solo el paquete: la config (~/.config/zed/settings.json) queda editable
  # desde el propio Zed, sin gestionarla con programs.zed-editor.
  home.packages = [ pkgs.zed-editor ];
}
