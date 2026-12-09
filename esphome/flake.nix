{
  description = "ESPHome configs for the ESP32 room nodes";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, agenix, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };

      # ESPHome downloads prebuilt ESP-IDF/PlatformIO toolchains that are linked
      # against glibc and expect a normal /lib64 loader, which NixOS doesn't
      # have. Wrapping ESPHome in an FHS environment gives those binaries a
      # working loader without touching the host config.
      esphomeFhs = pkgs.buildFHSEnv {
        name = "esphome";
        targetPkgs =
          ps: with ps; [
            esphome
            zlib
            libusb1
            openssl
            git
            cacert
          ];
        runScript = "esphome";
      };
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = [
          esphomeFhs
          pkgs.esptool
          pkgs.usbutils
          agenix.packages.${system}.default
        ];
      };

      formatter.${system} = pkgs.nixfmt-tree;
    };
}
