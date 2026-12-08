package com.myproject.jnidemo;

class HelloNative {

    static {
        System.loadLibrary("hellonative");
    }

   public static native int printf(String str);

   public static void main(String[] args) {

        System.out.println("Calling native C function...");

        int result = printf("Hello from Java 27 and JNI with Clang 23!");

        System.out.println("Native function returned: " + result);
    }
}
