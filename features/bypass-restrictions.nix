{
  inputs,
  mkModuleOption,
  ...
}: let
  util = inputs.self.util;
in {
  options.modules.nixos = mkModuleOption "bypass-restrictions" ({...}: {
    imports = [
      inputs.zapret-discord-youtube.nixosModules.withTestTools
    ];

    services.zapret-discord-youtube = {
      # Using zapret on openwrt instead, enable when unable to connect to wifi
      enable = false;
      # Run to select a strategy, remove `configName` and run:
      # ``` sh
      # sudo zapret-test-strategies
      # ````
      configName = "general";
    };
  });

  options.modules.homeManager = mkModuleOption "bypass-restrictions" ({
    pkgs,
    lib,
    ...
  }: {
    home.packages = with pkgs; [
      zapret

      v2rayn
    ];

    xdg.dataFile = with pkgs;
      lib.mkMerge [
        (util.linkFiles "usr/share/" "./" zapret)

        (util.linkFiles "bin/" "v2rayN/bin/xray/" xray)
        (util.linkFiles "bin/" "v2rayN/bin/sing_box/" sing-box)
      ];
  });
}
