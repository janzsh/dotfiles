{ ... }:

{
  # Servicio de contraseñas (Secret Service / gnome-keyring) sin el escritorio
  # GNOME completo. Lo desbloquea greetd al iniciar sesión (greetd.nix) y los
  # portales de sway/hyprland lo usan para org.freedesktop.impl.portal.Secret.
  services.gnome.gnome-keyring.enable = true;
}
