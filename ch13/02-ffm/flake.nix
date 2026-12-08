
{
  description = "Java 27 FFM SoundFileReverser with libsndfile";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      forAllSystems = nixpkgs.lib.genAttrs systems;

      mkApp = system:
        let
          pkgs = import nixpkgs {
            inherit system;
          };

          java = pkgs.jdk27;
          sndfile = pkgs.lib.getLib pkgs.libsndfile;

        in
        pkgs.stdenvNoCC.mkDerivation {
          pname = "sound-file-reverser";
          version = "1.0.0";

          src = pkgs.lib.cleanSource ./.;

          nativeBuildInputs = [
            java
            pkgs.makeWrapper
          ];

          dontConfigure = true;

          buildPhase = ''
            runHook preBuild

            mkdir -p classes

            javac \
              -d classes \
              src/main/java/com/myproject/ffidemo/SoundFileReverser.java

            jar \
              --create \
              --file sound-file-reverser.jar \
              --main-class com.myproject.ffidemo.SoundFileReverser \
              -C classes .

            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall

            mkdir -p "$out/share/java"
            mkdir -p "$out/bin"

            install -Dm644 \
              sound-file-reverser.jar \
              "$out/share/java/sound-file-reverser.jar"

            makeWrapper ${java}/bin/java \
              "$out/bin/sound-file-reverser" \
              --add-flags "--enable-native-access=ALL-UNNAMED -jar $out/share/java/sound-file-reverser.jar" \
              --set JAVA_HOME "${java}" \
              --set LIBSNDFILE_DIR "${sndfile}"

            runHook postInstall
          '';

          meta = {
            description = "Java 27 FFM audio file reverser";
            platforms = systems;
          };
        };

    in
    {
      # Application packages
      packages = forAllSystems (system: {
        default = mkApp system;
        sound-file-reverser = mkApp system;
      });

      # Runnable applications
      apps = forAllSystems (system:
        let
          app = mkApp system;
        in
        {
          default = {
            type = "app";
            program = "${app}/bin/sound-file-reverser";
          };
        }
      );

      # Development environment
      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs {
            inherit system;
          };

          java = pkgs.jdk27;
          sndfile = pkgs.lib.getLib pkgs.libsndfile;

        in
        {
          default = pkgs.mkShell {
            packages = [
              java
              sndfile
              pkgs.pkg-config
              pkgs.tree
              pkgs.python3
            ];

            JAVA_HOME = "${java}";
            LIBSNDFILE_DIR = "${sndfile}";

            shellHook = ''
              export PKG_CONFIG_PATH="${sndfile}/lib/pkgconfig:''${PKG_CONFIG_PATH:-}"

              echo "=================================="
              echo "Java 27 + libsndfile environment"
              echo "=================================="

              echo "Platform: ${system}"

              echo ""
              echo "Java:"
              java -version
              javac -version

              echo ""
              echo "libsndfile:"
              pkg-config --modversion sndfile

              echo ""
              echo "Native library:"
              find "$LIBSNDFILE_DIR/lib" \
                -maxdepth 1 \
                -name '*sndfile*' \
                -print

              echo ""
              echo "Environment:"
              echo "JAVA_HOME=$JAVA_HOME"
              echo "LIBSNDFILE_DIR=$LIBSNDFILE_DIR"

              echo ""
              echo "Project:"
              tree -L 7 -I 'out|result'
            '';
          };
        });
    };
}
