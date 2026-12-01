{
  config',
  inputs,
  mkModuleOption,
  ...
}: let
  util = inputs.self.util;
in {
  options.modules.nixos = mkModuleOption "zsh" ({...}: {
    # Required for Home Manager Zsh to work
    programs.zsh = {
      enable = true;
      enableCompletion = false;
      enableGlobalCompInit = false;
    };

    environment.pathsToLink = ["/share/zsh"];
  });

  options.modules.homeManager = mkModuleOption "zsh" ({
    config,
    pkgs,
    lib,
    packageHomeFiles,
    ...
  }: {
    imports = with config'.modules.homeManager; [
      stowfulZsh
    ];

    nixpkgs.allowedUnfreePackages = lib.optionals config.nixpkgs.allowSomeUnfree [
      "zsh-abbr"
    ];

    programs.stow-zsh = {
      enable = true;
      plugins = with pkgs;
        [
          zsh-defer
          (util.zsh-plugin-w-path zsh-fast-syntax-highlighting "share/zsh/plugins/")
          # Breaks `select-word-style`, does not worth it
          # (util.zsh-plugin-w-path zsh-autopair "share/zsh/")
          zsh-fzf-tab
          (util.zsh-plugin-w-path zsh-autosuggestions "share/zsh/plugins/")
          pkgs.master.zsh-autocomplete
        ]
        ++ (lib.optionals config.nixpkgs.allowSomeUnfree [
          (util.zsh-plugin-w-path zsh-abbr "share/zsh/")
        ]);
    };

    home.packages = with pkgs; [
      fzf
      starship
      carapace
      atuin
      z-lua
      eza
    ];

    home.file = lib.mkMerge [
      (packageHomeFiles "sh")
      (packageHomeFiles "zsh")
      (packageHomeFiles "atuin")
    ];
  });
}
