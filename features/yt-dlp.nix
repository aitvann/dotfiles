{mkModuleOption, ...}: {
  options.modules.homeManager = mkModuleOption "yt-dlp" ({pkgs, ...}: {
    nixpkgs.overlays = [
      (final: prev: {
        # Workaround https://github.com/yt-dlp/yt-dlp/issues/12482#issuecomment-2867953965
        yt-dlp = prev.yt-dlp.overrideAttrs (old: {
          # Plugins
          propagatedBuildInputs =
            (old.propagatedBuildInputs or [])
            ++ [
              (final.python3Packages.bgutil-ytdlp-pot-provider
                 # Break recursion
                .override {yt-dlp = final.coreutils;})
            ];
        });
      })
    ];

    # TODO: Install as SystemD service
    services.podman = {
      enable = true;
      containers.bgutil-ytdlp-pot-provider = {
        image = "docker.io/brainicism/bgutil-ytdlp-pot-provider:${pkgs.python3Packages.bgutil-ytdlp-pot-provider.version}";
        ports = ["4416:4416"];
      };
    };

    home.packages = with pkgs; [
      yt-dlp
    ];
  });
}
