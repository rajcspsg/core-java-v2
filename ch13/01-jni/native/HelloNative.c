#include "com_myproject_jnidemo_HelloNative.h"
#include <stdio.h>
#include <jni.h>

 JNIEXPORT jint JNICALL Java_com_myproject_jnidemo_HelloNative_printf(
    JNIEnv *env, jclass cl, jstring jstr) {
        const char *cstr = (*env)->GetStringUTFChars(env, jstr, NULL);
        int numchars = printf("%s", cstr);
        (*env)->ReleaseStringUTFChars(env, jstr, cstr);
        return numchars;
}
