
#Generate a test WAV file

```python3
mkdir -p sound

python3 - <<'PY'
import wave
import math
import struct

sample_rate = 44100
duration = 5
frequency = 440

with wave.open("sound/input.wav", "wb") as wav:
    wav.setnchannels(2)
    wav.setsampwidth(2)
    wav.setframerate(sample_rate)

    for i in range(sample_rate * duration):
        sample = int(
            16000 * math.sin(
                2 * math.pi * frequency * i / sample_rate
            )
        )

        wav.writeframesraw(struct.pack("<hh", sample, sample))

print("Created sound/input.wav")
PY
```

Useful Nix Commands

A quick reference for building, running, debugging, and maintaining the Java 27 FFM SoundFileReverser project using Nix Flakes.

1. Development Environment
Command	Description
nix develop	Enter the project development environment
nix develop -c java -version	Check Java version
nix develop -c javac -version	Check Java compiler version
nix develop -c pkg-config --modversion sndfile	Check libsndfile version
nix develop -c bash	Start Bash inside the development environment
2. Build and Run
Command	Description
nix build	Build the application JAR and executable wrapper
nix build -L	Build with detailed logs
nix build --show-trace	Display detailed evaluation errors
nix run .#default	Run the application
nix run .#default -- sound/input.wav sound/output.wav	Run with input and output files
./result/bin/sound-file-reverser sound/input.wav sound/output.wav	Run the built executable directly
nix flake check	Validate flake outputs
3. Inspect Flake Configuration
Command	Description
nix flake show	Display available flake outputs
nix flake metadata	Display flake metadata
nix flake check --show-trace	Validate with detailed error traces
`
