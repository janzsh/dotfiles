{ config, pkgs, ... }:

let
  # Spring Boot Language Server: no está en nixpkgs; se toma el .vsix estable de
  # Open VSX (trae el jar del servidor y las extensiones para jdtls).
  springBootTools = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "vscode-spring-boot";
    version = "2.4.1";
    src = pkgs.fetchurl {
      url = "https://open-vsx.org/api/VMware/vscode-spring-boot/${version}/file/VMware.vscode-spring-boot-${version}.vsix";
      hash = "sha256-aXHyu8UTqUTn+QfkjsaPZISNaJYw1WFr9U7wgDNJ9u0=";
    };
    nativeBuildInputs = [ pkgs.unzip ];
    unpackPhase = "unzip -q $src 'extension/language-server/*' 'extension/jars/*'";
    installPhase = "cp -r extension $out";
  };

  # Jars que lua/plugins/lang/java.lua carga desde $NVIM_JAVA_TOOLS: lombok
  # (agente de jdtls), java-debug y java-test (bundles de jdtls) y Spring Boot.
  vsx = ext: "${ext}/share/vscode/extensions/${ext.vscodeExtUniqueId}/server";
  javaTools = pkgs.linkFarm "nvim-java-tools" [
    { name = "lombok.jar"; path = "${pkgs.lombok}/share/java/lombok.jar"; }
    { name = "java-debug"; path = vsx pkgs.vscode-extensions.vscjava.vscode-java-debug; }
    { name = "java-test"; path = vsx pkgs.vscode-extensions.vscjava.vscode-java-test; }
    { name = "spring-boot"; path = springBootTools; }
  ];
in
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    # Sin esto home-manager escribe ~/.config/nvim/init.lua y choca con el
    # symlink del directorio entero. Así el init.lua del módulo (desactivar
    # proveedores) se inyecta por el wrapper y ~/.config/nvim queda libre.
    sideloadInitLua = true;
    # Herramientas que lazy.nvim y los plugins esperan en el PATH. Los LSP/
    # formateadores se añaden aquí (no con mason: sus binarios no corren en NixOS).
    extraPackages = with pkgs; [
      # base (lazy, telescope, treesitter)
      git gcc gnumake ripgrep fd tree-sitter
      # image.nvim (previsualizar imágenes en neo-tree)
      imagemagick
      # lua (lua/plugins/lang/lua.lua)
      lua-language-server stylua
      # go (goimports viene en gotools; delve para nvim-dap-go)
      go gopls gotools delve
      # python (lua/plugins/lang/python.lua; debugpy para nvim-dap-python)
      basedpyright ruff python3Packages.debugpy
      # toml
      taplo
      # json (jsonls)
      vscode-langservers-extracted
      # sql (lua/plugins/lang/sql.lua): LSP de Postgres + formateo
      postgres-language-server sqlfluff
      # typescript/javascript (lua/plugins/lang/typescript.lua; eslint LSP viene
      # en vscode-langservers-extracted, js-debug en vscode-js-debug)
      vtsls prettierd vscode-js-debug
      # rust (lua/plugins/lang/rust.lua): rust-analyzer/rustfmt/clippy vienen del
      # toolchain (nix/modules/dev/rust.nix); aquí solo codelldb para depurar
      vscode-extensions.vadimcn.vscode-lldb.adapter
      # java (lua/plugins/lang/java.lua): jdtls trae su propio JDK; el de los
      # proyectos es GraalVM (nix/modules/dev/java.nix). Jars en javaTools.
      jdt-language-server
      # kotlin (lua/plugins/lang/kotlin.lua): LSP básico + formato
      kotlin-language-server ktlint
    ];
    extraWrapperArgs = [ "--set" "NVIM_JAVA_TOOLS" "${javaTools}" ];
  };

  # Enlace directo al repo (como sway/quickshell): editar la config Lua no
  # requiere rebuild, y lazy-lock.json queda escribible dentro del repo.
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "/home/janz/dotfiles/config/nvim";
}
