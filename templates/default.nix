let
  minimal = {
    path = ./minimal;
    description = "Minimal example of Nix-on-Droid system config.";
  };
in
{
  default = minimal;
  inherit minimal;

  home-manager = {
    path = ./home-manager;
    description = "Minimal example of Nix-on-Droid system config with home-manager.";
  };

  advanced = {
    path = ./advanced;
    description = "Advanced example of Nix-on-Droid system config with home-manager.";
  };
}
