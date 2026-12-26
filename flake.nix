{
  description = "kuchiyose";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let pkgs = nixpkgs.legacyPackages.${system};
      in {
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [ cargo rustc rustfmt clippy rust-analyzer perl ];
        };

        # `nix develop .#cross` — compile and link the macOS binaries on Linux
        # (build.yml); running them still takes a Mac. The SDK is a build input
        # only, and Rust comes from rustup, so every released binary is built by
        # the same compiler.
        devShells.cross = pkgs.mkShellNoCC {
          packages = [ pkgs.cargo-zigbuild ];
          # Rust's own minimum macOS versions. cargo-zigbuild before 0.24 ignores
          # MACOSX_DEPLOYMENT_TARGET and drops every other way to name one, and zig's
          # default is newer; so name them where it calls zig.
          CARGO_ZIGBUILD_ZIG_PATH = pkgs.writeShellScript "zig" ''
            set -- "''${@/aarch64-macos-none/aarch64-macos.11.0-none}"
            exec ${pkgs.zig}/bin/zig "''${@/x86_64-macos-none/x86_64-macos.10.12-none}"
          '';
          SDKROOT = pkgs.runCommand "macos-sdk-26.1" { } ''
            mkdir -p "$out"
            tar -xJf ${
              pkgs.fetchurl {
                url = "https://github.com/joseluisq/macosx-sdks/releases/download/26.1/MacOSX26.1.sdk.tar.xz";
                sha256 = "beee7212d265a6d2867d0236cc069314b38d5fb3486a6515734e76fa210c784c";
              }
            } --strip-components=1 -C "$out"
          '';
        };
      });
}
