#ifndef FUNCTIONS_H
#define FUNCTIONS_H

#include <string>

struct Point {
    double x;
    double y;
};

double function_value(Point point);

double golden_search(Point point, int coordinate, double left, double right, double eps);

Point coordinate_descent(Point start, double eps, int& iterations, double& time_ms, const std::string& file_name);
Point gauss_seidel(Point start, double eps, int& iterations, double& time_ms, const std::string& file_name);
Point nelder_mead(Point start, double eps, double step, int& iterations, double& time_ms, const std::string& file_name);

#endif
