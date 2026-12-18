{
  config,
  pkgs,
  llmAgents,
  ...
}:

let
  port = 3773;

  # T3 expects an `opencode` executable, while the OpenCode 2 package installs
  # its binary as `opencode2` so it can coexist with v1. Expose it under the
  # name T3 looks for.
  opencodeCompat = pkgs.runCommand "opencode2-as-opencode" { } ''
    mkdir -p $out/bin
    ln -s ${llmAgents.opencode2}/bin/opencode2 $out/bin/opencode
  '';

  t3code = llmAgents.t3code.override {
    providerPackages = [ opencodeCompat ];
  };
in
{
  home.packages = [ t3code ];

  systemd.user.services.t3code = {
    Unit = {
      Description = "T3 Code server";
      After = [
        "network.target"
        "agenix.service"
      ];
    };
    Service = {
      ExecStart = "${t3code}/bin/t3 serve --host 0.0.0.0 --port ${toString port}";
      WorkingDirectory = config.home.homeDirectory;
      EnvironmentFile = [
        "%t/agenix/openrouter-api-key"
        "%t/agenix/opencode-api-key"
        "-%h/.config/opencode-web.env"
      ];
      Restart = "always";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
