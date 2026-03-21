{
  description = "OpenVizsla";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-darwin"
        "x86_64-linux"
      ];
      eachSystem = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = eachSystem (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.stdenv.mkDerivation {
            pname = "libov";
            version = "0-unstable";
            src = ./.;

            nativeBuildInputs = [ pkgs.pkg-config ];
            buildInputs = [ pkgs.libusb1 ];

            preBuild = ''
              makeFlagsArray+=(
                "CFLAGS=-I${pkgs.libusb1.dev}/include/libusb-1.0"
                ${pkgs.lib.optionalString pkgs.stdenv.isDarwin ''
                  "SO_LDFLAGS=-dynamiclib -L${pkgs.libusb1}/lib -lusb-1.0"
                ''}
                ${pkgs.lib.optionalString pkgs.stdenv.isLinux ''
                  "LDFLAGS=-L${pkgs.libusb1}/lib -lusb-1.0"
                ''}
              )
            '';

            installPhase = ''
              runHook preInstall

              mkdir -p $out/lib
              cp libov.* $out/lib/

              runHook postInstall
            '';
          };
        }
      );

      devShells = eachSystem (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            inputsFrom = [
              self.packages.${system}.default
            ];
            packages = with pkgs; [
              python3
              python3Packages.crcmod
            ];
          };
        }
      );
    };
}
