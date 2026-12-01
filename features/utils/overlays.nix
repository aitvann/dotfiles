{
  inputs,
  mkModuleOption,
  ...
}: let
  mkOverlayModule = {...}: {
    nixpkgs.overlays = [
      inputs.nur.overlays.default

      (final: prev: {
        master = import inputs.nixpkgs-master {inherit (prev.stdenv.hostPlatform) system;};
        multiverse = import inputs.multiverse {inherit (prev.stdenv.hostPlatform) system;};
        nix-alien = inputs.nix-alien.packages.${prev.stdenv.hostPlatform.system}.default;
      })
    ];
  };
in {
  options.modules.nixos = mkModuleOption "overlays" mkOverlayModule;
  options.modules.homeManager = mkModuleOption "overlays" mkOverlayModule;
}
