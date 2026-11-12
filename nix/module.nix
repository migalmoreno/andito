{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;

  cfg = config.services.andito;

  hardened = {
    NoNewPrivileges = true;
    PrivateTmp = true;
    PrivateDevices = true;
    ProtectSystem = "strict";
    ProtectHome = true;
    ProtectClock = true;
    ProtectControlGroups = true;
    ProtectHostname = true;
    ProtectKernelLogs = true;
    ProtectKernelModules = true;
    ProtectKernelTunables = true;
    ProtectProc = "invisible";
    RestrictRealtime = true;
    RestrictSUIDSGID = true;
    RemoveIPC = true;
    LockPersonality = true;
  };
in
{
  options.services.andito = {
    enable = mkEnableOption "Andito, a web aggregator for image galleries";

    backendPackage = mkOption {
      type = types.package;
      description = "The Andito backend package (from this flake's `packages.backend`).";
    };

    frontendPackage = mkOption {
      type = types.package;
      description = "The Andito frontend package (from this flake's `packages.frontend`).";
    };

    user = mkOption {
      type = types.str;
      default = "andito";
      description = "User account under which Andito runs.";
    };

    group = mkOption {
      type = types.str;
      default = "andito";
      description = "Group under which Andito runs.";
    };

    address = mkOption {
      type = types.str;
      default = "127.0.0.1";
      description = "Address the backend listens on.";
    };

    port = mkOption {
      type = types.port;
      default = 5000;
      description = "Port the backend listens on.";
    };

    apiUrl = mkOption {
      type = types.str;
      default = "http://localhost:${toString cfg.port}";
      description = ''
        Public URL of the backend, as seen by the browser. This is exposed to
        the frontend through the runtime {file}`config.json`.
      '';
    };

    configFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = ''
        Path to a custom {file}`config.json` served to the frontend, overriding
        the one generated from {option}`services.andito.apiUrl` and the bundled
        default gallery-dl configuration. The file is added to the Nix store, so
        do not store secrets in it.
      '';
    };

    frontend = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Serve the compiled frontend as static files with nginx.";
      };

      address = mkOption {
        type = types.str;
        default = "127.0.0.1";
        description = "Address the frontend listens on.";
      };

      port = mkOption {
        type = types.port;
        default = 8080;
        description = "Port the frontend listens on.";
      };

      openFirewall = mkOption {
        type = types.bool;
        default = false;
        description = "Open the frontend port in the firewall.";
      };
    };

    settings = mkOption {
      type = types.attrsOf types.str;
      default = { };
      description = "Extra environment variables passed to the backend.";
    };
  };

  config = mkIf cfg.enable {
    users.users.${cfg.user} = {
      isSystemUser = true;
      group = cfg.group;
    };
    users.groups.${cfg.group} = { };

    networking.firewall = mkIf cfg.frontend.openFirewall {
      allowedTCPPorts = [ cfg.frontend.port ];
    };

    systemd.services.andito-backend = {
      description = "Andito backend";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      environment = {
        BACKEND_HOST = cfg.address;
        BACKEND_PORT = toString cfg.port;
      }
      // cfg.settings;
      serviceConfig = hardened // {
        ExecStart = lib.getExe cfg.backendPackage;
        User = cfg.user;
        Group = cfg.group;
        DynamicUser = true;
        Restart = "on-failure";
      };
    };

    systemd.services.andito-frontend = mkIf cfg.frontend.enable {
      description = "Andito frontend";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      serviceConfig = hardened // {
        ExecStart =
          let
            configJson =
              if cfg.configFile != null then
                cfg.configFile
              else
                pkgs.writeText "andito-config.json" (
                  builtins.toJSON {
                    apiUrl = cfg.apiUrl;
                    gallery-dl = {
                      output.mode = null;
                      extractor.browser = "chrome";
                    };
                  }
                );
          in
          "${lib.getExe pkgs.nginx} -e stderr -c ${
            pkgs.writeText "andito-frontend-nginx.conf" ''
              daemon off;
              pid /run/andito-frontend/nginx.pid;
              error_log stderr;
              events { }
              http {
                include ${pkgs.nginx}/conf/mime.types;
                default_type application/octet-stream;
                access_log off;
                error_log stderr;
                server {
                  listen ${cfg.frontend.address}:${toString cfg.frontend.port};
                  root ${cfg.frontendPackage};
                  index index.html;
                  location = /config.json {
                    alias ${configJson};
                  }
                  location / {
                    try_files $uri /index.html;
                  }
                }
              }
            ''
          }";
        User = cfg.user;
        Group = cfg.group;
        RuntimeDirectory = "andito-frontend";
        RuntimeDirectoryMode = "0700";
        Restart = "on-failure";
      };
    };
  };

  meta.maintainers = [ ];
}
