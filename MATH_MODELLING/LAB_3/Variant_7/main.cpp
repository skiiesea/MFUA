#include <iostream>
#include "functions.h"

int main() {
    try {
        prepare();
        foo1();
        foo2();
        foo3();
        foo4();
        foo5();
        std::cout<<"Calculations completed. Open results.txt and SVG files."<<std::endl;
    } catch(const std::exception& error) {
        std::cout<<"Error: "<<error.what()<<std::endl;
        return 1;
    }
    return 0;
}
