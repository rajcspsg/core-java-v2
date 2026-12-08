
package com.myproject.ffidemo;

import java.lang.foreign.*;
import java.lang.invoke.MethodHandle;
import java.nio.file.Path;

import static java.lang.foreign.ValueLayout.*;

public class SoundFileReverser {

    static final int SFM_READ = 0x10;
    static final int SFM_WRITE = 0x20;

    static final StructLayout SF_INFO = MemoryLayout.structLayout(
        JAVA_LONG.withName("frames"),
        JAVA_INT.withName("samplerate"),
        JAVA_INT.withName("channels"),
        JAVA_INT.withName("format"),
        JAVA_INT.withName("sections"),
        JAVA_INT.withName("seekable")
    );

    public static void main(String[] args) throws Throwable {

        String inputFile = args.length > 0
            ? args[0] : "sound/input.wav";

        String outputFile = args.length > 1
            ? args[1] : "sound/output.wav";

        // Locate platform-specific libsndfile
        String libraryDir = System.getenv("LIBSNDFILE_DIR");

        if (libraryDir == null) {
            throw new IllegalStateException(
                "LIBSNDFILE_DIR environment variable is not set"
            );
        }

        Path libraryPath = Path.of(
            libraryDir,
            "lib",
            System.mapLibraryName("sndfile")
        );

        Linker linker = Linker.nativeLinker();

        try (Arena arena = Arena.ofConfined()) {

            SymbolLookup sndfile = SymbolLookup.libraryLookup(
                libraryPath,
                arena
            );

            MethodHandle sf_open = linker.downcallHandle(
                sndfile.findOrThrow("sf_open"),
                FunctionDescriptor.of(
                    ADDRESS, ADDRESS, JAVA_INT, ADDRESS
                )
            );

            MethodHandle sf_close = linker.downcallHandle(
                sndfile.findOrThrow("sf_close"),
                FunctionDescriptor.of(JAVA_INT, ADDRESS)
            );

            MethodHandle sf_readf_float = linker.downcallHandle(
                sndfile.findOrThrow("sf_readf_float"),
                FunctionDescriptor.of(
                    JAVA_LONG, ADDRESS, ADDRESS, JAVA_LONG
                )
            );

            MethodHandle sf_writef_float = linker.downcallHandle(
                sndfile.findOrThrow("sf_writef_float"),
                FunctionDescriptor.of(
                    JAVA_LONG, ADDRESS, ADDRESS, JAVA_LONG
                )
            );

            MemorySegment info = arena.allocate(SF_INFO);

            MemorySegment cInputPath =
                arena.allocateFrom(inputFile);

            MemorySegment inFile = (MemorySegment) sf_open.invoke(
                cInputPath, SFM_READ, info
            );

            if (inFile.equals(MemorySegment.NULL)) {
                throw new RuntimeException(
                    "sf_open failed: " + inputFile
                );
            }

            MemorySegment outFile = MemorySegment.NULL;

            try {
                long frames = info.get(
                    JAVA_LONG,
                    SF_INFO.byteOffset(
                        MemoryLayout.PathElement.groupElement("frames")
                    )
                );

                int channels = info.get(
                    JAVA_INT,
                    SF_INFO.byteOffset(
                        MemoryLayout.PathElement.groupElement("channels")
                    )
                );

                if (frames < 0 || channels <= 0 ||
                    frames > Integer.MAX_VALUE / channels) {
                    throw new IllegalArgumentException(
                        "Audio file is too large to process as a Java array"
                    );
                }

                long totalSamples = frames * channels;

                System.out.println("Frames: " + frames);
                System.out.println("Channels: " + channels);

                // Allocate native memory
                MemorySegment audioIn =
                    arena.allocate(JAVA_FLOAT, totalSamples);

                // Read audio frames
                long actualFrames = (long) sf_readf_float.invoke(
                    inFile, audioIn, frames
                );

                if (actualFrames != frames) {
                    throw new RuntimeException(
                        "Failed to read all audio frames"
                    );
                }

                // Copy native samples into Java
                float[] audioSamples = audioIn.toArray(JAVA_FLOAT);

                // Reverse audio frames
                for (int f = 0; f < frames / 2; f++) {

                    for (int c = 0; c < channels; c++) {

                        int i = f * channels + c;

                        int j = (int) (
                            (frames - 1 - f) * channels + c
                        );

                        float temp = audioSamples[i];

                        audioSamples[i] = audioSamples[j];

                        audioSamples[j] = temp;
                    }
                }

                // Open output file using input audio metadata
                MemorySegment cOutputPath =
                    arena.allocateFrom(outputFile);

                outFile = (MemorySegment) sf_open.invoke(
                    cOutputPath, SFM_WRITE, info
                );

                if (outFile.equals(MemorySegment.NULL)) {
                    throw new RuntimeException(
                        "sf_open failed: " + outputFile
                    );
                }

                // Copy Java samples into native memory
                MemorySegment audioOut =
                    arena.allocateFrom(JAVA_FLOAT, audioSamples);

                // Write reversed audio
                actualFrames = (long) sf_writef_float.invoke(
                    outFile, audioOut, frames
                );

                if (actualFrames != frames) {
                    throw new RuntimeException(
                        "Failed to write all audio frames"
                    );
                }

                System.out.println(
                    "Reversed " + inputFile + " to " + outputFile
                );

            } finally {

                // Close native files even if processing fails
                if (!outFile.equals(MemorySegment.NULL)) {
                    sf_close.invoke(outFile);
                }

                sf_close.invoke(inFile);
            }
        }
    }
}
