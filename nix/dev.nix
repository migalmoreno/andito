{
  config,
  pkgs,
  inputs,
  andito,
}:
{
  process-compose."default" = {
    cli.environment.PC_DISABLE_TUI = true;
    cli.options.no-server = true;
    settings.processes = {
      backend = {
        command = "${andito.devVenv}/bin/flask run --host=0.0.0.0 --debug";
        environment = {
          FLASK_APP = "andito";
        };
      };
      frontend = {
        command = "${pkgs.nodejs}/bin/npx vite --host 0.0.0.0";
      };
    };
  };

  devShells.default = pkgs.mkShell {
    buildInputs = with pkgs; [ nodejs ];
    shellHook = ''
      export PATH="${andito.devVenv}/bin:$PATH"
      export FLASK_APP=andito
      npm install
    '';
  };
}
