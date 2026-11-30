{
  config,
  lib,
  pkgs,
  ...
}:
{
  age.secrets = {
    openrouter-api-key.file = ../../secrets/openrouter-api-key.age;
    opencode-api-key.file = ../../secrets/opencode-api-key.age;
  };

  home.packages = with pkgs; [
    dua
    duf
    fd
    silver-searcher
    figurine
  ];

  home.file.".hushlogin".text = "";

  programs.bash = {
    enable = true;
    initExtra = ''
      if [[ -n "$SSH_TTY" ]]; then
        ${pkgs.figurine}/bin/figurine -f 3d.flf $(hostname)
      fi
    '';
    bashrcExtra = ''
      # Secrets are KEY=VALUE without export, so auto-export while sourcing.
      set -a
      if [ -f ${config.age.secrets.openrouter-api-key.path} ]; then
        source ${config.age.secrets.openrouter-api-key.path}
      fi
      if [ -f ${config.age.secrets.opencode-api-key.path} ]; then
        source ${config.age.secrets.opencode-api-key.path}
      fi
      set +a

      # home-manager only exports session variables (FZF_DEFAULT_OPTS, ...) from
      # ~/.profile, i.e. in login shells. A plain ssh login gets them, but any
      # non-login shell (ssh command, editor/opencode terminal, panes spawned by
      # a service, mosh) silently loses them and fzf falls back to its default
      # bottom-up layout. Source them for every shell; the file guards itself.
      hm_session_vars="${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh"
      if [ -f "$hm_session_vars" ]; then
        . "$hm_session_vars"
      fi
      unset hm_session_vars
    '';
    historyControl = [ "ignoredups" ];
    shellAliases = {
      opencode = "opencode2";
      nix-shell-unstable = "nix-shell -I nixpkgs=channel:nixpkgs-unstable";
    };
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      line_break.disabled = false;
      gcloud.disabled = true;
    };
  };

  programs.zoxide = {
    enable = true;
    options = [
      "--cmd"
      "cd"
    ];
  };

  programs.eza = {
    enable = true;
    enableBashIntegration = true;
    icons = "auto";
    extraOptions = [
      "--group-directories-first"
    ];
  };

  programs.fzf = {
    enable = true;
    enableBashIntegration = true;
    defaultCommand = "fd --type f --hidden --strip-cwd-prefix --exclude .git";
    fileWidgetCommand = "fd --type f --hidden --strip-cwd-prefix --exclude .git";
    changeDirWidgetCommand = "fd --type d --hidden --strip-cwd-prefix --exclude .git";
    defaultOptions = [
      "--height 50%"
      "--border sharp"
      "--no-scrollbar"
      "--layout reverse"
      "--cycle"
    ];
  };

  programs.atuin = {
    enable = true;
    flags = [
      "--disable-up-arrow"
      "--disable-ctrl-r"
    ];
  };

  programs.zellij = {
    enable = true;
    settings = {
      default_layout = "compact";
      pane_frames = false;
      on_force_close = "quit";
    };
  };

  programs.btop = {
    enable = true;
  };

  programs.vim = {
    enable = true;
  };

  programs.nix-index = {
    enable = true;
    enableBashIntegration = true;
  };

  programs.bat = {
    enable = true;
  };
}
