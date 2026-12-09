{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.wyoming;

  jarvisModel = pkgs.fetchurl {
    url = "https://huggingface.co/datasets/praharshbhatt/jarvis-piper-checkpoints/resolve/main/onnx/en_GB-jarvis-medium.onnx";
    hash = "sha256-CyIrQ8uIKqwlxOsbZIyA/YVd5CM1Hcd4wBEC5XjDpk0=";
  };

  jarvisConfig = pkgs.fetchurl {
    url = "https://huggingface.co/datasets/praharshbhatt/jarvis-piper-checkpoints/resolve/main/onnx/en_GB-jarvis-medium.onnx.json";
    hash = "sha256-jhichuBVtnKjOAzGjhx0/oggaxsLXFsax5G1URkhvpA=";
  };

  jarvisVoice = pkgs.linkFarm "piper-voice-en_GB-jarvis-medium" [
    {
      name = "en_GB-jarvis-medium.onnx";
      path = jarvisModel;
    }
    {
      name = "en_GB-jarvis-medium.onnx.json";
      path = jarvisConfig;
    }
  ];

  almaModel = pkgs.fetchurl {
    url = "https://huggingface.co/rhasspy/piper-voices/resolve/main/sv/sv_SE/alma/medium/sv_SE-alma-medium.onnx";
    hash = "sha256-91RV62r+sdueKQXVvX5BFa/NNxDg05m2pAmBdm0y/tw=";
  };

  almaConfig = pkgs.fetchurl {
    url = "https://huggingface.co/rhasspy/piper-voices/resolve/main/sv/sv_SE/alma/medium/sv_SE-alma-medium.onnx.json";
    hash = "sha256-aSQ4CJL3aa+pL8ayj/kdVYaQ1/tOPvjL+CHO+tyPOP4=";
  };

  almaVoice = pkgs.linkFarm "piper-voice-sv_SE-alma-medium" [
    {
      name = "sv_SE-alma-medium.onnx";
      path = almaModel;
    }
    {
      name = "sv_SE-alma-medium.onnx.json";
      path = almaConfig;
    }
  ];

  halModel = pkgs.fetchurl {
    url = "https://huggingface.co/campwill/HAL-9000-Piper-TTS/resolve/main/hal.onnx";
    hash = "sha256-DgjILcAnvHK4uDkySAFwniBejCAcyuFxuS43pmTZQ2E=";
  };

  halConfig = pkgs.fetchurl {
    url = "https://huggingface.co/campwill/HAL-9000-Piper-TTS/resolve/main/hal.onnx.json";
    hash = "sha256-y2+CwD/J5tsfO2l4uWAbq5hU+SxA06BoFQGUS4wmdF4=";
  };

  halVoice = pkgs.linkFarm "piper-voice-hal" [
    {
      name = "hal.onnx";
      path = halModel;
    }
    {
      name = "hal.onnx.json";
      path = halConfig;
    }
  ];
in
{
  options.homelab.wyoming = {
    enable = lib.mkEnableOption "Wyoming voice services (Piper TTS, Whisper STT, OpenWakeWord)";
  };

  config = lib.mkIf cfg.enable {
    services.wyoming.piper.servers."en" = {
      enable = true;
      voice = "en_GB-jarvis-medium";
      uri = "tcp://0.0.0.0:10200";
      extraArgs = [
        "--data-dir"
        "${jarvisVoice}"
      ];
      lengthScale = 1.08;
    };

    services.wyoming.piper.servers."hal" = {
      enable = true;
      voice = "hal";
      uri = "tcp://0.0.0.0:10202";
      extraArgs = [
        "--data-dir"
        "${halVoice}"
      ];
      lengthScale = 1.15;
    };

    services.wyoming.piper.servers."sv" = {
      enable = true;
      voice = "sv_SE-alma-medium";
      uri = "tcp://0.0.0.0:10201";
      extraArgs = [
        "--data-dir"
        "${almaVoice}"
      ];
    };

    services.wyoming.faster-whisper.servers."en" = {
      enable = true;
      sttLibrary = "faster-whisper";
      model = "base-int8";
      language = "en";
      uri = "tcp://0.0.0.0:10300";
      device = "cpu";
    };

    services.wyoming.openwakeword = {
      enable = true;
      uri = "tcp://0.0.0.0:10400";
    };

    networking.firewall.allowedTCPPorts = [
      10200
      10201
      10202
      10300
      10400
    ];
  };
}
