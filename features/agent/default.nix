{
  config',
  inputs,
  mkModuleOption,
  ...
}: {
  options.modules.homeManager = mkModuleOption "agent" ({
    pkgs,
    lib,
    osConfig,
    packageHomeFiles,
    ...
  }: {
    imports = with config'.modules.homeManager; [
      stowfulDocsMcpServer
    ];

    nixpkgs.overlays = [
      inputs.mcp-nixos.overlays.default
      (final: prev: {
        docs-mcp-server = final.callPackage ./docs-mcp-server.pkg.nix {};
        cratesio-mcp = final.callPackage ./cratesio-mcp.pkg.nix {};
        agents-lsp = final.callPackage ./agent-lsp.pkg.nix {};
        arch-wiki-docs = final.callPackage ./arch-wiki-docs.pkg.nix {};
      })
    ];

    services.docs-mcp-server.enable = true;

    # TODO: read from environment file
    systemd.user.services.docs-mcp-server.Service.Environment = [
      "OPENAI_API_BASE=\"http://localhost:11434/v1\""
      "OPENAI_API_KEY=\"none\""
      "DOCS_MCP_EMBEDDING_MODEL=\"EmbeddingGemma-2-VRAM-IGPU\""
    ];

    programs.pi-coding-agent = {
      enable = true;
    };

    home.packages = with pkgs; [
      openspec
      skills

      arch-wiki-docs

      docs-mcp-server
      cratesio-mcp
      agents-lsp
      mcp-nixos

      # Required for Pi to install extentions
      nodejs_22
    ];

    home.file = lib.mkMerge [
      (packageHomeFiles "pi-${osConfig.networking.hostName}")
      (packageHomeFiles "docs-mcp-server")
    ];
  });
}
