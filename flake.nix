{
  description = "Compiz-style desktop cube overlay for Quickshell on Hyprland";

  outputs =
    { self }:
    {
      homeManagerModules.default = ./nix/module.nix;
      homeManagerModules.hyprcube = ./nix/module.nix;
    };
}
