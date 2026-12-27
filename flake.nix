{
  description = "local system configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-master.url = "github:nixos/nixpkgs/master";
    multiverse.url = "github:fzakaria/nixpkgs-multiverse";
    nur.url = "github:nix-community/NUR";
    nur.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nix-alien.url = "github:thiagokokada/nix-alien";
    nix-alien.inputs.nixpkgs.follows = "nixpkgs";
    mcp-nixos.url = "github:utensils/mcp-nixos";
    mcp-nixos.inputs.nixpkgs.follows = "nixpkgs";
    deploy-rs.url = "github:serokell/deploy-rs";
    deploy-rs.inputs.nixpkgs.follows = "nixpkgs";
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:denful/import-tree";

    flatpaks.url = "github:in-a-dil-emma/declarative-flatpak/latest";

    zapret-discord-youtube.url = "github:kartavkun/zapret-discord-youtube";
    zapret-discord-youtube.inputs.nixpkgs.follows = "nixpkgs";

    current-location.url = "github:aitvann/current-location";
    current-location.inputs.nixpkgs.follows = "nixpkgs";

    advcpmv.url = "github:Gigahawk/advcpmv-flake";
    advcpmv.inputs.nixpkgs.follows = "nixpkgs";

    comfyui-nix.url = "github:utensils/comfyui-nix";
    comfyui-nix.inputs.nixpkgs.follows = "nixpkgs";

    llama-cpp-rdna.url = "github:stew675/llama.cpp/rdna-boosts";
    llama-cpp-rdna.inputs.nixpkgs.follows = "nixpkgs";

    llama-cpp.url = "github:ggml-org/llama.cpp/master";
    llama-cpp.inputs.nixpkgs.follows = "nixpkgs";

    qmd.url = "github:tobi/qmd";
    qmd.inputs.nixpkgs.follows = "nixpkgs";

    hyprland.url = "github:hyprwm/Hyprland";
    hyprland.inputs.nixpkgs.follows = "nixpkgs";

    hypr-dynamic-cursors.url = "github:VirtCode/hypr-dynamic-cursors";
    hypr-dynamic-cursors.inputs.hyprland.follows = "hyprland";

    hyprcursor-phinger.url = "github:jappie3/hyprcursor-phinger";
    hyprcursor-phinger.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = {
    flake-parts,
    nixpkgs,
    nur,
    home-manager,
    ...
  } @ inputs:
    flake-parts.lib.mkFlake {inherit inputs;} ({lib, ...}: {
      systems = ["x86_64-linux"];
      imports = let
        import-tree = inputs.import-tree.filterNot (lib.hasInfix ".pkg");
      in [
        flake-parts.flakeModules.modules
        home-manager.flakeModules.home-manager
        (import-tree ./features)
        (import-tree ./modules)
        (import-tree ./hosts)
        (import-tree ./users)
      ];

      perSystem = {
        system,
        pkgs,
        ...
      }: {
        _module.args.pkgs = import nixpkgs {
          inherit system;
          overlays = [nur.overlays.default];
        };

        devShells.default = pkgs.mkShell {
          IMPURITY_GROUPS = lib.concatStringsSep " " [
            "nvim"
            "tmux"
            "hypr"
            # It really likes to edit the settings file
            # "pi-pluto"
            "sh"
            "zsh"
            "kitty"
            "maintenance"
            "beets"
            "codebook"
            "ssh"
            "current-location"
            "file-manager"
            "terminal"
            "git-ui"
            "llama-swap"
          ];
          shellHook = ''
            export IMPURITY_PATH="$PWD"
          '';

          OPENAI_API_BASE = "http://localhost:11434/v1";
          OPENAI_API_KEY = "none";
          DOCS_MCP_EMBEDDING_MODEL = "EmbeddingGemma-2-VRAM-IGPU";

          buildInputs = with pkgs; [
            # Tools
            nixos-anywhere
            xray
            openssl
            pkgs.disko
            pkgs.nur.repos.rycee.mozilla-addons-to-nix

            # Editor tools
            efm-langserver
            prettier
            pandoc
            markdownlint-cli2

            codebook

            bash-language-server
            shellcheck
            shfmt

            nixd
            alejandra

            lua-language-server
            stylua

            tombi

            marksman
            clojure-lsp
            vimdoc-language-server

            # Agent tools
            nil
            python3
            # TODO: Use upstream after an update
            (import inputs.nixpkgs-master {inherit system;}).dasel
          ];
        };
      };
    });
}
