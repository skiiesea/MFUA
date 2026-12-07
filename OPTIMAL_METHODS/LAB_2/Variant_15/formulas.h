#ifndef FORMULAS_H
#define FORMULAS_H

#include "functions.h"

#include <cmath>
#include <fstream>

inline double function_value(Point point) {
    double x = point.x;
    double y = point.y;

    return 4 * x * x - 2.1 * x * x * x * x
        + x * x * x * x * x * x / 3
        + x * y - 4 * y * y + 4 * y * y * y * y;
}

inline double golden_section(Point point, int coordinate, double left, double right, double eps) {
    double ratio = (std::sqrt(5.0) - 1) / 2;

    double a = left;
    double b = right;
    double x1 = b - ratio * (b - a);
    double x2 = a + ratio * (b - a);

    Point p1 = point;
    Point p2 = point;

    if (coordinate == 0) {
        p1.x = x1;
        p2.x = x2;
    } else {
        p1.y = x1;
        p2.y = x2;
    }

    double f1 = function_value(p1);
    double f2 = function_value(p2);

    while (b - a > eps) {
        if (f1 < f2) {
            b = x2;
            x2 = x1;
            f2 = f1;
            x1 = b - ratio * (b - a);

            p1 = point;
            if (coordinate == 0) {
                p1.x = x1;
            } else {
                p1.y = x1;
            }
            f1 = function_value(p1);
        } else {
            a = x1;
            x1 = x2;
            f1 = f2;
            x2 = a + ratio * (b - a);

            p2 = point;
            if (coordinate == 0) {
                p2.x = x2;
            } else {
                p2.y = x2;
            }
            f2 = function_value(p2);
        }
    }

    return (a + b) / 2;
}

inline void save_iteration(std::ofstream& file, int number, Point point) {
    file << number << "," << point.x << "," << point.y << ","
        << function_value(point) << "\n";
}

inline Point coordinate_descent(Point start, double eps, int& iterations, std::string file_name) {
    Point current = start;

    std::ofstream file(file_name);
    file << "iteration,x1,x2,f\n";
    save_iteration(file, 0, current);

    iterations = 0;

    for (int i = 0; i < 10000; i++) {
        Point old = current;
        Point next = current;

        next.x = golden_section(old, 0, old.x - 0.5, old.x + 0.5, eps / 10);
        next.y = golden_section(old, 1, old.y - 0.5, old.y + 0.5, eps / 10);

        current = next;
        iterations = i + 1;
        save_iteration(file, iterations, current);

        double dx = current.x - old.x;
        double dy = current.y - old.y;

        if (std::sqrt(dx * dx + dy * dy) < eps) {
            break;
        }
    }

    file.close();
    return current;
}

inline Point gauss_seidel(Point start, double eps, int& iterations, std::string file_name) {
    Point current = start;

    std::ofstream file(file_name);
    file << "iteration,x1,x2,f\n";
    save_iteration(file, 0, current);

    iterations = 0;

    for (int i = 0; i < 10000; i++) {
        Point old = current;

        current.x = golden_section(current, 0, current.x - 0.5, current.x + 0.5, eps / 10);
        current.y = golden_section(current, 1, current.y - 0.5, current.y + 0.5, eps / 10);

        iterations = i + 1;
        save_iteration(file, iterations, current);

        double dx = current.x - old.x;
        double dy = current.y - old.y;

        if (std::sqrt(dx * dx + dy * dy) < eps) {
            break;
        }
    }

    file.close();
    return current;
}

inline Point nelder_mead(Point start, double eps, double step, int& iterations, std::string file_name) {
    Point points[3];

    points[0] = start;
    points[1].x = start.x + step;
    points[1].y = start.y;
    points[2].x = start.x;
    points[2].y = start.y + step;

    std::ofstream file(file_name);
    file << "iteration,x1,x2,f\n";

    iterations = 0;

    for (int i = 0; i < 10000; i++) {
        if (function_value(points[0]) > function_value(points[1])) {
            Point temp = points[0];
            points[0] = points[1];
            points[1] = temp;
        }

        if (function_value(points[1]) > function_value(points[2])) {
            Point temp = points[1];
            points[1] = points[2];
            points[2] = temp;
        }

        if (function_value(points[0]) > function_value(points[1])) {
            Point temp = points[0];
            points[0] = points[1];
            points[1] = temp;
        }

        save_iteration(file, i, points[0]);

        double d01 = std::sqrt(
            (points[0].x - points[1].x) * (points[0].x - points[1].x)
            + (points[0].y - points[1].y) * (points[0].y - points[1].y));

        double d02 = std::sqrt(
            (points[0].x - points[2].x) * (points[0].x - points[2].x)
            + (points[0].y - points[2].y) * (points[0].y - points[2].y));

        double d12 = std::sqrt(
            (points[1].x - points[2].x) * (points[1].x - points[2].x)
            + (points[1].y - points[2].y) * (points[1].y - points[2].y));

        double size = d01;
        if (d02 > size) {
            size = d02;
        }
        if (d12 > size) {
            size = d12;
        }

        double f0 = function_value(points[0]);
        double f1 = function_value(points[1]);
        double f2 = function_value(points[2]);

        double difference = std::fabs(f0 - f1);
        if (std::fabs(f0 - f2) > difference) {
            difference = std::fabs(f0 - f2);
        }

        if (size < eps && difference < eps) {
            iterations = i;
            break;
        }

        Point center;
        center.x = (points[0].x + points[1].x) / 2;
        center.y = (points[0].y + points[1].y) / 2;

        Point reflected;
        reflected.x = 2 * center.x - points[2].x;
        reflected.y = 2 * center.y - points[2].y;

        double reflected_value = function_value(reflected);

        if (reflected_value < f0) {
            Point expanded;
            expanded.x = center.x + 2 * (reflected.x - center.x);
            expanded.y = center.y + 2 * (reflected.y - center.y);

            if (function_value(expanded) < reflected_value) {
                points[2] = expanded;
            } else {
                points[2] = reflected;
            }
        } else if (reflected_value < f1) {
            points[2] = reflected;
        } else {
            Point contracted;

            if (reflected_value < f2) {
                contracted.x = center.x + 0.5 * (reflected.x - center.x);
                contracted.y = center.y + 0.5 * (reflected.y - center.y);

                if (function_value(contracted) <= reflected_value) {
                    points[2] = contracted;
                } else {
                    points[1].x = points[0].x + 0.5 * (points[1].x - points[0].x);
                    points[1].y = points[0].y + 0.5 * (points[1].y - points[0].y);
                    points[2].x = points[0].x + 0.5 * (points[2].x - points[0].x);
                    points[2].y = points[0].y + 0.5 * (points[2].y - points[0].y);
                }
            } else {
                contracted.x = center.x + 0.5 * (points[2].x - center.x);
                contracted.y = center.y + 0.5 * (points[2].y - center.y);

                if (function_value(contracted) < f2) {
                    points[2] = contracted;
                } else {
                    points[1].x = points[0].x + 0.5 * (points[1].x - points[0].x);
                    points[1].y = points[0].y + 0.5 * (points[1].y - points[0].y);
                    points[2].x = points[0].x + 0.5 * (points[2].x - points[0].x);
                    points[2].y = points[0].y + 0.5 * (points[2].y - points[0].y);
                }
            }
        }

        iterations = i + 1;
    }

    if (function_value(points[0]) > function_value(points[1])) {
        Point temp = points[0];
        points[0] = points[1];
        points[1] = temp;
    }
    if (function_value(points[1]) > function_value(points[2])) {
        Point temp = points[1];
        points[1] = points[2];
        points[2] = temp;
    }
    if (function_value(points[0]) > function_value(points[1])) {
        Point temp = points[0];
        points[0] = points[1];
        points[1] = temp;
    }

    save_iteration(file, iterations, points[0]);
    file.close();

    return points[0];
}

#endif
