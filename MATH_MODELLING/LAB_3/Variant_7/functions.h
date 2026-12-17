#pragma once
#include <cmath>

double y1(double x, double a0, double a1, double a2) {
    return a0 + a1 * x - a2 * x * x;
}

double production(double k, double l, double a, double alpha, double beta) {
    return a * std::pow(k, alpha) * std::pow(l, beta);
}

double demand(double p, double a, double b) {
    return a - b * p;
}

double supply(double p, double a, double b) {
    return a + b * p;
}

double utility(double x, double y, double alpha, double beta) {
    return std::pow(x, alpha) * std::pow(y, beta);
}

double torn1(double d, double a, double e) {
    return a * d / (d + e);
}

double torn2(double d, double b, double f, double g) {
    return d > f ? b * (d - f) / (d + g) : 0.0;
}

double torn3(double d, double c, double h, double k) {
    return d > h ? c * d * (d - h) / (d + k) : 0.0;
}

double elasticity_torn1(double d, double e) {
    return e / (d + e);
}

double elasticity_torn2(double d, double f, double g) {
    return d > f ? d * (f + g) / ((d - f) * (d + g)) : 0.0;
}

double elasticity_torn3(double d, double h, double k) {
    return d > h ? 1.0 + d * (h + k) / ((d - h) * (d + k)) : 0.0;
}