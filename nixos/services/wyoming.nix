{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.wyoming;

  jarvisModel = pkgs.fetchurl {
    url = "https://huggingface.co/jgkawell/jarvis/resolve/main/en/en_GB/jarvis/high/jarvis-high.onnx";
    hash = "sha256-l5GHfZwJn6u/ML4oJeARRRw5s0MeIegehm9bZQfnKZM=";
  };

  jarvisConfigRaw = pkgs.fetchurl {
    url = "https://huggingface.co/jgkawell/jarvis/resolve/main/en/en_GB/jarvis/high/jarvis-high.onnx.json";
    hash = "sha256-0Lh3LYHB2i/N/XnpC/8Cf0bwQEUOHeuJtDqfaxlGxac=";
  };

  jarvisConfig = pkgs.runCommand "en_GB-jarvis-high.onnx.json" { nativeBuildInputs = [ pkgs.jq ]; } ''
    jq '.dataset = "en_GB-jarvis-high" | .language.code = "en-gb-x-rp"' ${jarvisConfigRaw} > $out
  '';

  jarvisVoice = pkgs.linkFarm "piper-voice-en_GB-jarvis-high" [
    {
      name = "en_GB-jarvis-high.onnx";
      path = jarvisModel;
    }
    {
      name = "en_GB-jarvis-high.onnx.json";
      path = jarvisConfig;
    }
  ];

  almaModel = pkgs.fetchurl {
    url = "https://huggingface.co/yeagersthlm/piper-voice-sv-alma/resolve/main/sv_SE-alma-medium.onnx";
    hash = "sha256-tL/s0i4wzyj1FO7qBsDaRAvhchQ1plLQVx7mWWPOj2U=";
  };

  almaConfig = pkgs.fetchurl {
    url = "https://huggingface.co/rhasspy/piper-voices/resolve/main/sv/sv_SE/alma/medium/sv_SE-alma-medium.onnx.json";
    hash = "sha256-aSQ4CJL3aa+pL8ayj/kdVYaQ1/tOPvjL+CHO+tyPOP4=";
  };

  almaVoice = pkgs.linkFarm "piper-voice-alma" [
    {
      name = "alma.onnx";
      path = almaModel;
    }
    {
      name = "alma.onnx.json";
      path = almaConfig;
    }
  ];

  halModel = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/dividebysandwich/piper-voice-models/main/HAL9000-denoised/en_US-hal_6409-medium.onnx";
    hash = "sha256-uWc8TKp46S7Axr4O2D/jr6bc3X+5lkuu54UwVTkRrGQ=";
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
      voice = "en_GB-jarvis-high";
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
      voice = "alma";
      uri = "tcp://0.0.0.0:10201";
      extraArgs = [
        "--data-dir"
        "${almaVoice}"
      ];
      lengthScale = 0.9;
      noiseScale = 0.8;
      noiseWidth = 0.6;
    };

    services.wyoming.faster-whisper.servers."en" = {
      enable = true;
      sttLibrary = "faster-whisper";
      model = "base-int8";
      language = "en";
      uri = "tcp://0.0.0.0:10300";
      device = "cpu";
      initialPrompt = "Smart home voice commands for lights and switches in Living Room, Kitchen, Master Bedroom, Office, Bedroom Elliot, Bedroom Lea, TV Room, Laundry, and Closet. Turn on the lights. Turn off the lights.";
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
