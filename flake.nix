{
  description = "A very basic flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
  };

  outputs = { self, nixpkgs }:
  let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    buildObjects = {
      srcs,
      includeDerivation ? null,
    }: (map (src: rec { 
      objderivation = pkgs.stdenv.mkDerivation {
        dontUnpack = true;
        inherit src;
        name = "${pkgs.lib.baseNameOf "${src}"}";

        buildPhase = (if includeDerivation != null then "export CPATH=${includeDerivation}/include\n" else "") + ''
          gcc -c $src -o object.o
        '';
        installPhase = ''
          mkdir -p $out/lib
          mv object.o $out/lib/object.o
        '';
      };

      storePath = "${objderivation}/lib/object.o";
    }) srcs);
  in {
    buildApp = {
      sourceFiles,
      includeDir ? null,
      pname,
      version,
      buildInputs ? [],
      env ? {},
    }: let
      includeDerivation = if includeDir != null then
        pkgs.stdenv.mkDerivation {
          pname = "${pname}-includes";
          inherit version;
          src = includeDir;
          buildPhase = "";
          installPhase = ''
            mkdir -p $out/include
            mv * $out/include
          '';
        }
      else null;

      objects = buildObjects { srcs = sourceFiles; includeDerivation = includeDerivation; };
      storePaths = pkgs.lib.strings.concatStringsSep " " (map (x: x.storePath) objects);

      installPhase = if includeDerivation != null then
        ''
          mkdir -p $out/bin
          ln -s ${includeDerivation}/include $out/include 
          export CPATH=${includeDerivation}/include
          gcc -o $out/bin/${pname} ${storePaths}
        ''
      else
        ''
          mkdir -p $out/bin
          gcc -o $out/bin/${pname} ${storePaths}
        '';
        
    in pkgs.stdenv.mkDerivation {
      inherit pname version buildInputs env installPhase;
      dontUnpack = true;
    };
 nix log /nix/store/lyp2q36mmykgci9hbr0n5flgl77cchzr-67l5b6a8p194dzhsci1kl83k82qpc8l8-lesbian.c.drv
  };
}
