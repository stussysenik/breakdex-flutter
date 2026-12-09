{
  description = "Breakdex Flutter dev environment";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      # Flutter's darwin support is aarch64-only in nixpkgs; Linux covers CI.
      systems = [ "aarch64-darwin" "aarch64-linux" "x86_64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      devShells = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = [
              # Pin the 3.41 line the repo's .metadata and CI workflows pin.
              # nixpkgs' default `flutter` is newer; flutter341 is 3.41.9.
              pkgs.flutter341
              # nixpkgs dropped Node 20 at EOL (2026-04-30); release.yml still
              # says 20, so 22 is the nearest LTS the shell can provide.
              pkgs.nodejs_22
              pkgs.jq
              pkgs.sqlite
              pkgs.ruby
              pkgs.cocoapods
            ];

            shellHook = ''
              echo "breakdex dev shell"
              echo "  flutter $(flutter --version 2>/dev/null | head -n1)"
              echo "  node    $(node --version)"
              echo "  exit with 'exit', verify with './verify.sh --quick'"
            '';
          };
        });
    };
}
