{ config, ... }:
{
  users.users.claes = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "dialout"
      "input"
      "docker"
      "kvm"
    ];
    hashedPasswordFile = config.age.secrets.user-claes-password.path;
  };
}
