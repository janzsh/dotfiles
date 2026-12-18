{ pkgs, ... }:

{
  # IntelliJ IDEA para Java y Kotlin (unfree; allowUnfree ya está en true en flake.nix).
  home.packages = [ pkgs.jetbrains.idea ];
}
