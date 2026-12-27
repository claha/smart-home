let
  naruto = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBwSq5lZGTwwD48EwSs+/go931lbRpi5yVuRJQR6rD3d"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDrRe8L+iqVPs43Ax+B7z97H4I0W+0MwrfXz6OpVcb34"
  ];
  claes = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGO2k5rXeGp/j8osRdxDfsv6GJ3ngmMic2yalepytUzb"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICXxs27iBNhUjfPK55mGV+SXfdfco7auHTcBNZPUrbvf"
  ];
  luffy = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMlhYm7+ZyPcFTCjqpgz3QPgedfSEq1M6dkNKY0way69"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEWCgyl+ULikm6SQdNFAHB80ffrpcu4fwVk7l+epZckl"
  ];
  eren = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHHk3L/1g9kKtaEK5qDKrLZlZduOQ2z4t8vyfz4geIhJ"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHDFtb0gNaYyFPHK/mYjdpdvcLxUf6kiEhTAF8FXHwHV"
  ];
in
{
  "openrouter-api-key.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "opencode-api-key.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "pocket-id.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "karakeep.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "home-assistant.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "rustfs-access-key.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "rustfs-secret-key.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "restic-s3.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "restic-password.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "opencode-web-password.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "home-assistant-token.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
  "gatus-push-token.age".publicKeys = claes ++ naruto ++ luffy;
  "duckdns-token.age".publicKeys = claes ++ luffy;
  "user-claes-password.age".publicKeys = claes;
  "user-manager-password.age".publicKeys = claes ++ naruto ++ luffy ++ eren;
}
