let
  # udev can create the /dev/disk/by-partlabel/<label> symlink a moment
  # AFTER disko's `partprobe` + `udevadm trigger` + `udevadm settle` return
  # (known race, see https://github.com/nix-community/disko/issue/739). Wait for the device
  # node to actually appear before mkfs runs, so the deploy stays a single
  # command with no manual SSH intervention.
  waitForDevice = ''
    for i in $(seq 1 60); do
      [ -e "$device" ] && break
      sleep 1
    done
    if [ ! -e "$device" ]; then
      echo "ERROR: $device never appeared (udev not creating by-partlabel symlink?)" >&2
      exit 1
    fi
  '';
in {
  disko.devices = {
    disk = {
      master = {
        device = "/dev/sda";
        type = "disk";
        content = {
          type = "gpt";
          partitions = {
            boot = {
              size = "1M";
              type = "EF02"; # for grub MBR
            };
            ESP = {
              size = "1G";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                # disko will pass it as a single argument
                # mkfs.vfat: Label can't start with a space character
                # thus no space
                # Use `ESP` instead of `NIXBOOT` to be compatible with
                # Cloud Init image: https://github.com/Mo0nbase/nix-danbo
                extraArgs = ["-nNIXBOOT"];
                preCreateHook = waitForDevice;
              };
            };
            root = {
              size = "100%";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
                # Use `nixos` instead of `NIXROOT` to be compatible with
                # Cloud Init image: https://github.com/Mo0nbase/nix-danbo
                extraArgs = ["-L NIXROOT"];
                preCreateHook = waitForDevice;
              };
            };
          };
        };
      };
    };
  };
}
