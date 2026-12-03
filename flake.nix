{
  description = "Rayfish Linux CLI and daemon";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          manifest = fromTOML (builtins.readFile ./Cargo.toml);
          testShell = pkgs.writeShellScript "rayfish-test-shell" ''
            export PATH="${pkgs.lib.makeBinPath [ pkgs.coreutils ]}:$PATH"
            exec ${pkgs.runtimeShell} "$@"
          '';
          rayfish = pkgs.rustPlatform.buildRustPackage {
            pname = "rayfish";
            version = manifest.package.version;
            src = pkgs.lib.cleanSource ./.;

            cargoHash = "sha256-5RKEXjlqObWmAO5OfOxEB4UC6+1OCWKR+GeMdMjYf8s=";
            cargoBuildFlags = [
              "-p"
              "rayfish"
              "--bin"
              "ray"
            ];
            cargoTestFlags = [
              "-p"
              "rayfish"
            ];

            # SSH tests log in as the build user, whose sandbox shell is /noshell.
            # Supply a usable account shell for checks without changing the host.
            preCheck = ''
              export NSS_WRAPPER_PASSWD="$TMPDIR/rayfish-passwd"
              export NSS_WRAPPER_GROUP=/etc/group
              sed 's|:/noshell$|:${testShell}|' /etc/passwd > "$NSS_WRAPPER_PASSWD"
              export LD_PRELOAD="${pkgs.nss_wrapper}/lib/libnss_wrapper.so"
            '';
            postCheck = ''
              unset LD_PRELOAD NSS_WRAPPER_PASSWD NSS_WRAPPER_GROUP
            '';

            meta = {
              inherit (manifest.package) description homepage;
              license = pkgs.lib.licenses.mpl20;
              mainProgram = "ray";
              platforms = systems;
            };
          };
        in
        {
          inherit rayfish;
          default = rayfish;
        }
      );
    };
}
