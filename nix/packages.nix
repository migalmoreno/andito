{
  pkgs,
  lib,
  pyproject-nix,
  uv2nix,
  pyproject-build-systems,
  src,
}:
let
  workspace = uv2nix.lib.workspace.loadWorkspace { workspaceRoot = src; };

  overlay = workspace.mkPyprojectOverlay {
    sourcePreference = "wheel";
  };

  python = pkgs.python313;

  pythonSet =
    (pkgs.callPackage pyproject-nix.build.packages {
      inherit python;
    }).overrideScope
      (
        lib.composeManyExtensions [
          pyproject-build-systems.overlays.wheel
          overlay
        ]
      );

  venv = pythonSet.mkVirtualEnv "andito-env" workspace.deps.default;

  frontend = pkgs.buildNpmPackage {
    pname = "andito-frontend";
    version = "0.1.0";
    inherit src;

    npmDepsHash = "sha256-DLbfoKNRJWsEg3jT+v9V30tTMDCavb1NQzgpAeyB48w=";

    nativeBuildInputs = [ pkgs.git ];

    buildPhase = ''
      runHook preBuild
      npm run build
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out
      cp -r src/frontend/dist/. $out/
      runHook postInstall
    '';
  };

  backend = pkgs.writeShellApplication {
    name = "andito-backend";
    runtimeInputs = [ venv ];
    text = ''
      exec gunicorn -w 4 -b "''${BACKEND_HOST:-0.0.0.0}:''${BACKEND_PORT:-5000}" \
        --access-logfile - "andito:create_app()" "$@"
    '';
  };
in
{
  inherit backend frontend;

  devVenv = pythonSet.mkVirtualEnv "andito-dev-env" workspace.deps.all;
}
