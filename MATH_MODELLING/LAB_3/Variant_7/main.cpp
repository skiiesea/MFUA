#include <iostream>
#include "functions_declarations.h"
#include "functions.h"

int main() {
    prepare();
    foo1();
    foo2();
    foo3();
    foo4();
    foo5();
    std::cout<<"Calculations completed. Open results.txt, CSV and SVG files."<<std::endl;
    return 0;
}
