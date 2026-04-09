{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let pkgs = nixpkgs.legacyPackages.${system};
      in {
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [ curl git python3 ];

          shellHook = ''
            # Bootstrap pants if not present
            if [ ! -f pants ]; then
              curl -L -o pants https://pantsbuild.github.io/setup/pants
              chmod +x pants
            fi
          '';
        };
      });
}
