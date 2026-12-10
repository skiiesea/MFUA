#include <iostream>
#include <iomanip>
#include "functions.h"
#include "functions_declarations.h"

int main() {
    std::cout<<std::fixed<<std::setprecision(6);
    prepare();
    std::cout<<"Task 1:"<<std::endl;
    foo1();
    std::cout<<"Task 2:"<<std::endl;
    foo2();
    std::cout<<"Task 3:"<<std::endl;
    foo3();
    std::cout<<"Task 4:"<<std::endl;
    foo4();
    std::cout<<"Task 5:"<<std::endl;
    foo5();
    std::cout<<"Results saved to files."<<std::endl;
    return 0;
}
