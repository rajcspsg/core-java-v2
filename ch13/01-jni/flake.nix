
{
  description = "Java 27, NetBeans 32, Gradle 9, Clang 23 and JNI development";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };

        # Java 27
        jdk = pkgs.temurin-bin-27;

        # Clang 23
        llvm = pkgs.llvmPackages_23;
        clang = llvm.clang;
        lld = llvm.lld;

        # Platform
        isDarwin = pkgs.stdenv.hostPlatform.isDarwin;

        jniPlatform =
          if isDarwin then "darwin" else "linux";

        libraryName =
          if isDarwin
          then "libhellonative.dylib"
          else "libhellonative.so";

        # ==========================================
        # 1. Build JNI shared library
        # ==========================================

        dylib = pkgs.stdenv.mkDerivation {
          pname = "jnidemo-native";
          version = "1.0.0";

          src = ./.;

          nativeBuildInputs = [
            jdk
            clang
            lld
          ];

          buildPhase = ''
            runHook preBuild

            mkdir -p build/classes build/include build/lib

            echo "Generating JNI headers..."

            javac \
              -h build/include \
              -d build/classes \
              src/com/myproject/jnidemo/HelloNative.java

            echo "Compiling JNI library with Clang 23..."

            clang \
              ${if isDarwin then "-dynamiclib" else "-shared -fPIC"} \
              -I${jdk}/include \
              -I${jdk}/include/${jniPlatform} \
              -Ibuild/include \
              native/HelloNative.c \
              -o build/lib/${libraryName}

            runHook postBuild
          '';

          installPhase = ''
            mkdir -p $out/lib
            cp build/lib/${libraryName} $out/lib/
          '';
        };

        # ==========================================
        # 2. Build executable JAR
        # ==========================================

        jar = pkgs.stdenv.mkDerivation {
          pname = "jnidemo-jar";
          version = "1.0.0";

          src = ./.;

          nativeBuildInputs = [ jdk ];

          buildPhase = ''
            runHook preBuild

            mkdir -p build/classes build/jar

            echo "Compiling Java classes..."

            javac \
              -d build/classes \
              src/com/myproject/jnidemo/HelloNative.java

            echo "Creating executable JAR..."

            jar --create \
              --file build/jar/jnidemo.jar \
              --main-class com.myproject.jnidemo.HelloNative \
              -C build/classes .

            runHook postBuild
          '';

          installPhase = ''
            mkdir -p $out/share/java
            cp build/jar/jnidemo.jar $out/share/java/
          '';
        };

        # ==========================================
        # 3. Run using previously built JAR + dylib
        # ==========================================

        run = pkgs.writeShellApplication {
          name = "jnidemo-run";

          runtimeInputs = [ jdk ];

          text = ''
            echo "Running Java JNI application..."

            exec java \
              -Djava.library.path="${dylib}/lib" \
              -jar "${jar}/share/java/jnidemo.jar" "$@"
          '';
        };

        # ==========================================
        # 4. Default nix run launcher
        # ==========================================

        launcher = pkgs.writeShellApplication {
          name = "jnidemo";

          runtimeInputs = [ jdk ];

          text = ''
            exec "${run}/bin/jnidemo-run" "$@"
          '';
        };

      in {
        # ==========================================
        # Independent build packages
        # ==========================================

        packages = {
          default = dylib;
          inherit dylib jar run;
        };

        # ==========================================
        # Application commands
        # ==========================================

        apps = {
          default = {
            type = "app";
            program = "${launcher}/bin/jnidemo";
          };

          run = {
            type = "app";
            program = "${run}/bin/jnidemo-run";
          };
        };

        # ==========================================
        # Development environment
        # ==========================================

        devShells.default = pkgs.mkShell {
          packages = [
            jdk
            pkgs.netbeans
            pkgs.gradle_9

            clang
            lld
            llvm.libclang

            pkgs.cmake
            pkgs.gnumake
            pkgs.ninja
            pkgs.tree
          ];

          shellHook = ''
            export JAVA_HOME="${jdk}"
            export PATH="$JAVA_HOME/bin:$PATH"

            export CC="${clang}/bin/clang"
            export CXX="${clang}/bin/clang++"

            echo "=========================================="
            echo "Java / JNI / Clang Development Environment"
            echo "=========================================="
            echo "JAVA_HOME: $JAVA_HOME"
            echo "Java:      $(java -version 2>&1 | head -1)"
            echo "NetBeans:  ${pkgs.netbeans.version}"
            echo "Gradle:    $(gradle --version 2>&1 | grep Gradle | head -1)"
            echo "Clang:     $($CC --version 2>&1 | head -1)"
            echo "Clang++:   $($CXX --version 2>&1 | head -1)"
            echo "=========================================="
          '';
        };
      }
    );
}
