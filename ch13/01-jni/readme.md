to build the project run `nix build -L`.

The run the project after build, run the below command -

Available commands
Command

Description

nix build .#dylib

Build JNI .dylib

nix build .#jar

Build executable JAR

nix build .#run

Build launcher using existing build outputs

nix run .#run

Run using built JAR and dylib

```
nix run
```

Build dependencies and run

```
nix develop
```

Enter development environment

Recommended workflow
Build the native library:


```bash
nix build .#dylib
```

Build the Java JAR:


```bash
nix build .#jar
```

Run the application:


```bash
nix run .#run
```
Or run directly:


```bash
nix run
```

The distinction is important:


`nix run .#run` uses the two independently defined build outputs.

nix run also uses those outputs, but builds them automatically if necessary.

Nix caches successful builds, so it won't recompile unchanged sources unnecessarily.

Result: You now have independent build tasks for Java, JNI native compilation, and application execution, all managed through your Nix flake.
