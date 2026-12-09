# ESP32 room nodes

Three ESP32-WROOM-32 boards running ESPHome as Bluetooth proxies for Home
Assistant plus per-area WiFi/health telemetry. This directory is a standalone
flake; `../nixos` only holds the servers and the HA config.

| File               | Node                | Area        |
| ------------------ | ------------------- | ----------- |
| `living-room.yaml` | `esp32-living-room` | Living Room |
| `tv-room.yaml`     | `esp32-tv-room`     | TV Room     |
| `closet.yaml`      | `esp32-closet`      | Closet      |

`base.yaml` holds everything shared (WiFi, API/OTA, BLE proxy, health
sensors); a node file sets only `node_name` and `friendly_name` plus any
device-specific sensors.

## Commands

Run from this directory, in the devshell (`nix develop`, or `direnv allow`).

```console
esphome config living-room.yaml                     # validate, show resolved config
esphome run living-room.yaml --device /dev/ttyUSB0  # first flash, over USB
esphome run living-room.yaml                        # later flashes, over OTA
esphome logs living-room.yaml --device 192.168.1.164
```

`living-room` is at `192.168.1.164` (DHCP). This laptop has no mDNS resolver,
so `<node>.local` will not resolve: pass `--device <ip>` for OTA and logs, or
let `esphome run` discover the node itself.

A change is ready to flash when `esphome config <node>.yaml` exits 0.

## Conventions

- Shared behavior goes in `base.yaml`; per-node behavior goes in the node file.
- Secrets are agenix-encrypted: `secrets.yaml.age` is committed, the plaintext
  `secrets.yaml` is gitignored and is just a decrypted cache. Materialise it
  with `agenix -d secrets.yaml.age > secrets.yaml`; edit via
  `agenix -e secrets.yaml.age` (recipients in `agenix-rules.nix`). It must
  define `wifi_ssid`, `wifi_password`, `api_key`, `fallback_password`;
  missing it fails `esphome config` while loading `base.yaml`.
- `logger: level: DEBUG` and `baud_rate: 115200` are intentional: they make
  the USB serial console useful. Drop to `INFO` if the log volume hurts.
- Format Nix with `nix fmt` here; YAML style is enforced by the repo's
  pre-commit config (`yamllint --strict`).

## Gotchas

- `esphome` in the devshell is a `buildFHSEnv` wrapper (see `flake.nix`) that
  gives ESPHome's prebuilt ESP-IDF toolchains a glibc loader. Swapping in a
  plain nixpkgs `esphome` breaks compilation with
  `Could not start dynamically linked executable`.
- The living-room node sits at about -92 dBm, so OTA is slow (~2 min) and
  packets drop in bursts. Prefer the IP over mDNS and retry before assuming a
  node is dead.
- There is no ESPHome dashboard on purpose; compile/OTA/logs are all CLI. HA
  firmware-update buttons would need a Device Builder service somewhere.

## Home Assistant side

Bermuda (room presence) is installed from HA's built-in Marketplace, so it is
not in Nix. The core components it needs, plus `esphome` and `bluetooth`, are
declared in `../nixos/services/home-assistant.nix`.
