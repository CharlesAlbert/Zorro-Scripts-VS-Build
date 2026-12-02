// Hello.cpp - strategie Zorro minimale (valide la chaine de compilation DLL x86/x64).
#include <zorro.h>

DLLFUNC void run()
{
    BarPeriod = 60;
    if (is(INITRUN))
        printf("\nHello depuis une DLL C++ Zorro ! (compilee par la solution VS)");
}
