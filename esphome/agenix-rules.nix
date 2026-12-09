# agenix recipients for the ESP32 node secrets.
#
# Mirrors the `claes` group in ../nixos/secrets/agenix-rules.nix (public keys
# only): the user key that runs the agenix CLI, plus the laptop's host key.
{
  "secrets.yaml.age".publicKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGO2k5rXeGp/j8osRdxDfsv6GJ3ngmMic2yalepytUzb" # claes@archlinux-msi
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICXxs27iBNhUjfPK55mGV+SXfdfco7auHTcBNZPUrbvf" # ichigo
  ];
}
