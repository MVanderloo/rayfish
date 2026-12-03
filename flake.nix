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
