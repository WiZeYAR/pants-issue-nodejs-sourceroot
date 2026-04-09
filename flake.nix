{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };

        commonPackages = with pkgs; [ bash curl git cacert unzip ];

        systemLibraries = with pkgs; [ stdenv.cc.cc.lib zlib ];

        pantsRunner = pkgs.writeScript "pants-runner.sh" ''
          #!/usr/bin/env bash
          export PATH="${pkgs.unzip}/bin:$HOME/.local/bin:$PATH"
          export SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
          export REQUESTS_CA_BUNDLE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
          exec pants "$@"
        '';

        pantsFHS = pkgs.buildFHSEnv {
          name = "pants-fhs";
          targetPkgs = _: commonPackages ++ systemLibraries;
          runScript = "${pantsRunner}";
        };

        pantsWrapped = pkgs.writeShellScriptBin "pants" ''
          PANTS_LAUNCHER="$HOME/.local/bin/pants"

          if [ ! -f "$PANTS_LAUNCHER" ]; then
            echo "Downloading Pants launcher..." >&2
            ${pkgs.curl}/bin/curl -L https://static.pantsbuild.org/setup/get-pants.sh | ${pkgs.bash}/bin/bash
          fi

          exec ${pantsFHS}/bin/pants-fhs "$@"
        '';
      in {
        devShells.default = pkgs.mkShell {
          buildInputs = [ pantsWrapped ] ++ commonPackages ++ systemLibraries;

          shellHook = ''
            export LD_LIBRARY_PATH=${pkgs.stdenv.cc.cc.lib}/lib:$LD_LIBRARY_PATH
          '';
        };
      });
}
