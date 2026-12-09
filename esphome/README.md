# ESP32 room nodes

Three ESP32-WROOM-32 boards, one per Home Assistant area:

| File                 | Node                  | Area        |
| -------------------- | --------------------- | ----------- |
| `living-room.yaml`   | `esp32-living-room`   | Living Room |
| `tv-room.yaml`       | `esp32-tv-room`       | TV Room     |
| `closet.yaml`        | `esp32-closet`        | Closet      |

Each node is the same firmware: a Bluetooth proxy for Home Assistant plus
network/health telemetry. That is enough to be useful with zero extra
hardware, and every node is a blank slate for real sensors later (temperature,
humidity, PIR, relays, ... just appended to its YAML).

`base.yaml` holds everything shared; a node file only sets its name and area.
Home Assistant picks the entities up automatically once the node is on WiFi.

This directory is a standalone flake — the ESP32s are unrelated to the NixOS
servers in `../nixos`, so flashing does not need the server config. Everything
below runs from `esphome/`:

```console
nix develop        # the shell from ./flake.nix
# or once: direnv allow
```

## One-time setup

Secrets are in `secrets.yaml`, committed agenix-encrypted as
`secrets.yaml.age`. Materialise the plaintext on a fresh machine (the devshell
provides `agenix`):

```console
agenix -d secrets.yaml.age > secrets.yaml
```

`agenix -e secrets.yaml.age` edits them in place; recipients live in
`agenix-rules.nix`. The encrypted file is the source of truth, so make changes
through agenix and re-run the decrypt above. `secrets.yaml` must define every
`!secret` key in `base.yaml`: `wifi_ssid`, `wifi_password`, `api_key` (32
random bytes, base64) and `fallback_password`; without it `esphome config`
fails while loading `base.yaml`.

Validate a config (and see the fully resolved result, secrets included):

```console
esphome config living-room.yaml
```

## Flash the first node over USB

Plug the board into the laptop, check that it shows up:

```console
lsusb                  # CP210x or CH340
ls /dev/ttyUSB* /dev/ttyACM*
```

Then flash (first time only needs the serial port; `esphome` asks if the
device is ambiguous):

```console
esphome run living-room.yaml --device /dev/ttyUSB0
```

On first boot the node creates its own fallback AP (`esp32-living-room
fallback`) if the WiFi credentials are wrong, so it is hard to brick.

## Later flashes are OTA

```console
esphome run living-room.yaml     # finds the node over mDNS
esphome logs living-room.yaml    # stream logs
```

If mDNS is flaky, pass `--device 192.168.1.x`.

Repeat for `tv-room.yaml` and `closet.yaml`.

## In Home Assistant

The nodes appear as discovered ESPHome devices. Assign each one to the
matching area (Settings -> Devices & Services -> ESPHome -> node -> Area).
Entities per node:

- `sensor.*_wifi_signal` (dBm), `text_sensor.*_bssid`/`ssid`/`ip_address`
- `binary_sensor.*_status` (online/offline)
- `sensor.*_uptime`, `sensor.*_chip_temperature`, `sensor.*_free_heap`
- `button.*_restart`, firmware version sensor

Signal quality per area is the "WiFi coverage map": move a node, watch the
history, find the dead spots.

## No dashboard

Deliberately CLI-only: the nodes are configured once and rarely change, and
`esphome run` does compile + OTA + logs in one command. ESPHome 2026.11 removed
its built-in dashboard anyway (it moved to the separate Device Builder app),
and HA firmware updates require that app to be running somewhere, which isn't
worth it for three nodes.

If you ever want it, the wrapper lives in `flake.nix` here: add a second
`buildFHSEnv` with `runScript = "esphome-device-builder"` (the package is in
nixpkgs) and it will have the same working toolchains.

Bump ESPHome with `nix flake update` in this directory. It has its own
`flake.lock`, independent of `../nixos`.

## Presence tracking (next step)

The boards already scan BLE; adding per-device RSSI is a few lines in
`base.yaml` (commented example at the bottom). With all three nodes reporting,
the strongest signal is the current room:

- iOS/Android rotate their BLE address, so you need the device IRK
  (`ble_rssi`/`ble_presence` accept `irk:`); fixed-address tags just need a MAC.
- Home Assistant's `private_ble_device` integration resolves IRKs for
  phones/watches once you add them.
- Bermuda then turns that into per-area tracking. Install it from HA's built-in
  Marketplace (2026.11+) rather than Nix: it lands in the HA config dir, is
  covered by the HA backup, and has no Python requirements, so it works with
  the NixOS package. The core components it needs are declared in
  `services/home-assistant.nix`.

## Why the weird `esphome` wrapper

ESPHome downloads prebuilt ESP-IDF/PlatformIO toolchains linked against glibc.
On NixOS those fail with `Could not start dynamically linked executable`
because there is no `/lib64/ld-linux-x86-64.so.2`. The devshell wraps ESPHome
in `buildFHSEnv` (`flake.nix`), which gives the toolchains a normal loader.

The alternative is enabling `programs.nix-ld` on the host; the wrapper keeps
this repo self-contained and also works when you flash from another machine
that has the devshell.
