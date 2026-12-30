/* LibraryLink wrapper around pikchr(). */
#include <stdlib.h>
#include "WolframLibrary.h"
#include "WolframIOLibraryFunctions.h"

#define PIKCHR_PLAINTEXT_ERRORS 0x0001
#define PIKCHR_DARK_MODE        0x0002

char *pikchr(const char *zText, const char *zClass, unsigned int mFlags,
             int *pnWidth, int *pnHeight);

/* Result of the previous call. It is kept until the next call, so that it
** stays valid while the kernel reads the returned DataStore. */
static char *lastResult = NULL;

DLLEXPORT mint WolframLibrary_getVersion(void) {
    return WolframLibraryVersion;
}

DLLEXPORT int WolframLibrary_initialize(WolframLibraryData libData) {
    return LIBRARY_NO_ERROR;
}

DLLEXPORT void WolframLibrary_uninitialize(WolframLibraryData libData) {
    free(lastResult);
    lastResult = NULL;
}

/* {source, cssClass, darkMode (0|1)} -> DataStore[width, height, text]
** A negative width means that text is an error message. */
DLLEXPORT int pikchrRender(WolframLibraryData libData, mint argc,
                           MArgument *args, MArgument res) {
    if (argc != 3) return LIBRARY_FUNCTION_ERROR;

    char *source = MArgument_getUTF8String(args[0]);
    char *cssClass = MArgument_getUTF8String(args[1]);
    unsigned int flags = PIKCHR_PLAINTEXT_ERRORS;
    if (MArgument_getInteger(args[2])) flags |= PIKCHR_DARK_MODE;

    int width = 0, height = 0;
    free(lastResult);
    lastResult = pikchr(source, cssClass[0] ? cssClass : NULL, flags,
                        &width, &height);

    libData->UTF8String_disown(source);
    libData->UTF8String_disown(cssClass);
    if (!lastResult) return LIBRARY_MEMORY_ERROR;

    DataStore ds = libData->ioLibraryFunctions->createDataStore();
    libData->ioLibraryFunctions->DataStore_addInteger(ds, width);
    libData->ioLibraryFunctions->DataStore_addInteger(ds, height);
    libData->ioLibraryFunctions->DataStore_addString(ds, lastResult);
    MArgument_setDataStore(res, ds);
    return LIBRARY_NO_ERROR;
}
