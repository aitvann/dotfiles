{
  config',
  inputs,
  mkModuleOption,
  ...
}: {
  options.modules.nixos = mkModuleOption "venus-host" ({
    config,
    pkgs,
    lib,
    packageSystemFiles,
    ...
  }: {
    imports = with config'.modules.nixos; [stowfulAcme];

    nixpkgs.overlays = [
      (final: prev: {
        # HACK: until upstream adds support for versions ^5.0.0
        lego = pkgs.multiverse.versions.lego."4.35.2";
      })
    ];

    boot.loader.grub.enable = true;
    boot.loader.grub.efiSupport = false;
    boot.loader.grub.efiInstallAsRemovable = false;
    boot.loader.grub.devices = ["nodev"];
    # NOTE: Trying to use systemd-boot on every host.
    # But the host is unbootable this way
    # boot.loader.systemd-boot.enable = true;
    # boot.loader.efi.canTouchEfiVariables = true;

    networking.useDHCP = false;
    networking.interfaces.eth0.ipv4.addresses = [
      {
        address = "78.17.72.82";
        prefixLength = 32;
      }
    ];
    # networking.defaultGateway = "78.17.72.1";
    networking.interfaces.eth0.ipv4.routes = [
      {
        address = "0.0.0.0";
        prefixLength = 0;
        via = "78.17.72.1";
        options.onlink = "";
      }
    ];
    networking.interfaces.eth0.ipv6.addresses = [
      {
        address = "2a12:89c0:3:13::1";
        prefixLength = 64;
      }
    ];
    networking.interfaces.eth0.ipv6.routes = [
      {
        address = "::";
        prefixLength = 0;
        via = "fe80::1";
      }
    ];
    networking.nameservers = ["8.8.8.8"];

    # https://github.com/NixOS/nix/issues/2127#issuecomment-1465191608
    # https://github.com/serokell/deploy-rs/issues/25
    nix.settings.trusted-users = ["@wheel"];

    networking.firewall = {
      enable = true;
      # xray-vless/nginx, xray-ss, iptables, AdGuardHome
      allowedTCPPorts = [443 33964 80 3000];
      # nginx -> xray-hysteria, xray-ss
      allowedUDPPorts = [443 33964];

      # VLESS-Reality: forward remaining ports (udp:443 is forwarded by xray) to a mask site (wikipedia.org)
      extraForwardRules = ''
        iptables -t nat -A PREROUTING -i eth0 -p tcp --dport 80 -j DNAT --to-destination 185.15.59.224:80
      '';
    };

    services.openssh = {
      enable = true;
      # require public key authentication for better security
      settings.PasswordAuthentication = false;
      settings.KbdInteractiveAuthentication = false;
      ports = [7818];
    };
    # Enable SSH in the boot process.
    systemd.services.sshd.wantedBy = pkgs.lib.mkForce ["multi-user.target"];
    # https://github.com/serokell/deploy-rs/issues/78#issuecomment-894640157
    security.pam.sshAgentAuth.enable = true;

    # TODO: use cusom module so configuration from a default location is used instead
    services.xray = {
      enable = true;
      settingsFile = "${inputs.self}/stow-system/xray-${config.networking.hostName}/xray/config.json";
    };
    # The xray unit runs with DynamicUser, so reading the ACME certificate that
    # the hysteria inbound references needs the certificate's group.
    systemd.services.xray.serviceConfig.SupplementaryGroups = [config.services.nginx.group];

    services.nginx = {
      enable = true;
      package = pkgs.nginx.override {withStream = true;};
      enableReload = true;
    };

    security.acme.acceptTerms = true;
    security.acme.defaults.group = config.services.nginx.group;
    security.acme.defaults.email = "crayon_reprise128@simplelogin.com";
    security.acme.certs."observatory.st" = {
      domain = "observatory.st";
      tlsMode = true;
      tlsPort = 10443;
    };

    environment.etc = lib.mkMerge [
      (packageSystemFiles "nginx-venus")
      (packageSystemFiles "website")
    ];
  });
}
