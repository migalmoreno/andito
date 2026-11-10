{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default";
    flake-parts.url = "github:hercules-ci/flake-parts";
    process-compose-flake.url = "github:Platonic-Systems/process-compose-flake";
    pyproject-nix = {
      url = "github:pyproject-nix/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    uv2nix = {
      url = "github:pyproject-nix/uv2nix";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pyproject-build-systems = {
      url = "github:pyproject-nix/build-system-pkgs";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.uv2nix.follows = "uv2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (
      { self, ... }:
      {
        systems = import inputs.systems;
        imports = [ inputs.process-compose-flake.flakeModule ];
        flake.nixosModules.default =
          { lib, pkgs, ... }:
          {
            imports = [ ./nix/module.nix ];
            services.andito = {
              backendPackage = lib.mkDefault self.packages.${pkgs.stdenv.hostPlatform.system}.backend;
              frontendPackage = lib.mkDefault self.packages.${pkgs.stdenv.hostPlatform.system}.frontend;
            };
          };
        perSystem =
          { config, pkgs, ... }:
          let
            andito = import ./nix/packages.nix {
              inherit (inputs) pyproject-nix uv2nix pyproject-build-systems;
              inherit pkgs;
              inherit (pkgs) lib;
              src = ./.;
            };
          in
          {
            packages = {
              inherit (andito) backend frontend;
            };
          }
          // import ./nix/dev.nix {
            inherit
              config
              pkgs
              inputs
              andito
              ;
          };
      }
    );
}
