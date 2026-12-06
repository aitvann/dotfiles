{mkModuleOption, ...}: {
  options.modules.homeManager = mkModuleOption "minecraft" ({pkgs, ...}: {
    nixpkgs.overlays = [
      (final: prev: {
        prismlauncher = prev.prismlauncher.override {
          jdks = with pkgs; [
            graalvmPackages.graalvm-oracle_17
            graalvmPackages.graalvm-ce
            pkgs.multiverse.versions.graalvm-ce."21.0.2"
          ];
        };
      })
    ];

    nixpkgs.allowedUnfreePackages = [
      "graalvm-oracle"
    ];

    home.packages = with pkgs; [
      prismlauncher
      mcaselector
    ];
  });
}
