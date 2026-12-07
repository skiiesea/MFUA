#ifndef FORMULAS_H
#define FORMULAS_H

#include "functions.h"

inline double function_value(Point point) {
    double x = point.x;
    double y = point.y;

    return 4.0 * x * x - 2.1 * x * x * x * x
        + x * x * x * x * x * x / 3.0
        + x * y - 4.0 * y * y + 4.0 * y * y * y * y;
}

#endif
