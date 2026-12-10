#pragma once
#include <cmath>

double y1(double x,double a0,double a1,double a2) {
    return a0+a1*x-a2*x*x;
}

double production(double k,double l,double a,double alpha,double beta) {
    return a*pow(k,alpha)*pow(l,beta);
}

double demand(double p,double a,double b) {
    return a-b*p;
}

double supply(double p,double a,double b) {
    return a+b*p;
}

double utility(double x,double y,double alpha,double beta) {
    return pow(x,alpha)*pow(y,beta);
}

double torn1(double d,double a,double e) {
    return a*d/(d+e);
}

double torn2(double d,double b,double f,double g) {
    return b*(d-f)/(d+g);
}

double torn3(double d,double c,double h,double k) {
    return c*d*(d-h)/(d+k);
}
