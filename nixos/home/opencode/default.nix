{
  config,
  lib,
  pkgs,
  llmAgents,
  domain,
  ...
}:

let
  port = 8199;
in
{
  age.secrets = {
    openrouter-api-key.file = ../../secrets/openrouter-api-key.age;
    opencode-api-key.file = ../../secrets/opencode-api-key.age;
    opencode-web-password.file = ../../secrets/opencode-web-password.age;
  };

  programs.opencode = {
    enable = true;
    package = llmAgents.opencode2;
    settings = {
      model = "opencode-go/deepseek-v4.1-flash";
      share = "disabled";
      update = "disable";
      permissions = [
        {
          action = "external_directory";
          resource = "/tmp/*";
          effect = "allow";
        }
        {
          action = "read";
          resource = "/tmp/*";
          effect = "allow";
        }
        {
          action = "edit";
          resource = "/tmp/*";
          effect = "allow";
        }
      ];
    };
    web = {
      enable = true;
      extraArgs = [
        "--hostname"
        "0.0.0.0"
        "--port"
        (toString port)
        "--cors"
        "https://opencode-%H.${domain}"
      ];
    };
  };

  programs.bash.bashrcExtra = ''
    if [ -f "$XDG_RUNTIME_DIR/agenix/opencode-web-password" ]; then
      set -a
      . "$XDG_RUNTIME_DIR/agenix/opencode-web-password"
      set +a
    fi
  '';

  programs.bash.shellAliases.opencode = "opencode2 --server http://127.0.0.1:${toString port}";

  # Declarative API keys for the web service. Upstream only accepts a
  # single web.environmentFile, so attach both decrypted secrets here.
  # %t is systemd's specifier for $XDG_RUNTIME_DIR, where agenix
  # home-manager symlinks the secrets.
  systemd.user.services.opencode-web = {
    Unit.After = [ "agenix.service" ];
    Service.EnvironmentFile = [
      "%t/agenix/openrouter-api-key"
      "%t/agenix/opencode-api-key"
      "%t/agenix/opencode-web-password"
    ];
  };
}
