#pragma once
#include <string>

double getValue(std::string key);
double y1(double x,double a0,double a1,double a2);
double production(double k,double l,double a,double alpha,double beta);
double demand(double p);
double supply(double p);
double utility(double x,double y,double alpha,double beta);
double torn1(double d,double a,double e);
double torn2(double d,double b,double f,double g);
double torn3(double d,double c,double h,double k);
void saveGraph(std::string name,std::string title,double x[],double y[],int count);
void prepare();
void foo1();
void foo2();
void foo3();
void foo4();
void foo5();
