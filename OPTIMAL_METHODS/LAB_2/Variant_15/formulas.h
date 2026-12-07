#ifndef FORMULAS_H
#define FORMULAS_H

#include "functions.h"

#include <algorithm>
#include <array>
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
    double c = b - ratio * (b - a);
    double d = a + ratio * (b - a);

    Point p1 = point;
    Point p2 = point;

    if (coordinate == 0) {
        p1.x = c;
        p2.x = d;
    } else {
        p1.y = c;
        p2.y = d;
    }

    double f1 = function_value(p1);
    double f2 = function_value(p2);

    while (b - a > eps) {
        if (f1 < f2) {
            b = d;
            d = c;
            f2 = f1;
            c = b - ratio * (b - a);
            p1 = point;

            if (coordinate == 0) {
                p1.x = c;
            } else {
                p1.y = c;
            }

            f1 = function_value(p1);
        } else {
            a = c;
            c = d;
            f1 = f2;
            d = a + ratio * (b - a);
            p2 = point;

            if (coordinate == 0) {
                p2.x = d;
            } else {
                p2.y = d;
            }

            f2 = function_value(p2);
        }
    }

    return (a + b) / 2;
}

inline void save_iteration(std::ofstream& file, int number, Point point) {
    file << number << "," << point.x << "," << point.y << "," << function_value(point) << "\n";
}

inline Point coordinate_descent(Point start, double eps, int& iterations, std::string file_name) {
    Point current = start;
    std::ofstream file(file_name);
    file << "iteration,x1,x2,f\n";
    save_iteration(file, 0, current);

    iterations = 0;

    for (int i = 0; i < 10000; i++) {
        Point old = current;
        Point next = old;

        next.x = golden_section(old, 0, old.x - 0.5, old.x + 0.5, eps / 10);
        next.y = golden_section(old, 1, old.y - 0.5, old.y + 0.5, eps / 10);

        current = next;
        iterations = i + 1;
        save_iteration(file, iterations, current);

        if (std::sqrt((current.x - old.x) * (current.x - old.x)
            + (current.y - old.y) * (current.y - old.y)) < eps) {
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

        if (std::sqrt((current.x - old.x) * (current.x - old.x)
            + (current.y - old.y) * (current.y - old.y)) < eps) {
            break;
        }
    }

    file.close();
    return current;
}

inline Point nelder_mead(Point start, double eps, double step, int& iterations, std::string file_name) {
    std::array<Point, 3> points = {{
        {start.x, start.y},
        {start.x + step, start.y},
        {start.x, start.y + step}
    }};

    std::ofstream file(file_name);
    file << "iteration,x1,x2,f\n";
    iterations = 0;

    for (int i = 0; i < 10000; i++) {
        std::sort(points.begin(), points.end(), [](Point a, Point b) {
            return function_value(a) < function_value(b);
        });

        save_iteration(file, i, points[0]);

        double size = std::max({
            std::sqrt((points[0].x - points[1].x) * (points[0].x - points[1].x)
                + (points[0].y - points[1].y) * (points[0].y - points[1].y)),
            std::sqrt((points[0].x - points[2].x) * (points[0].x - points[2].x)
                + (points[0].y - points[2].y) * (points[0].y - points[2].y)),
            std::sqrt((points[1].x - points[2].x) * (points[1].x - points[2].x)
                + (points[1].y - points[2].y) * (points[1].y - points[2].y))
        });

        double difference = std::max(
            std::fabs(function_value(points[0]) - function_value(points[1])),
            std::fabs(function_value(points[0]) - function_value(points[2]))
        );

        if (size < eps && difference < eps) {
            iterations = i;
            break;
        }

        Point center = {
            (points[0].x + points[1].x) / 2,
            (points[0].y + points[1].y) / 2
        };

        Point reflected = {
            2 * center.x - points[2].x,
            2 * center.y - points[2].y
        };

        if (function_value(reflected) < function_value(points[0])) {
            Point expanded = {
                center.x + 2 * (reflected.x - center.x),
                center.y + 2 * (reflected.y - center.y)
            };

            if (function_value(expanded) < function_value(reflected)) {
                points[2] = expanded;
            } else {
                points[2] = reflected;
            }
        } else if (function_value(reflected) < function_value(points[1])) {
            points[2] = reflected;
        } else {
            Point contracted;

            if (function_value(reflected) < function_value(points[2])) {
                contracted.x = center.x + 0.5 * (reflected.x - center.x);
                contracted.y = center.y + 0.5 * (reflected.y - center.y);

                if (function_value(contracted) <= function_value(reflected)) {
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

                if (function_value(contracted) < function_value(points[2])) {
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

    std::sort(points.begin(), points.end(), [](Point a, Point b) {
        return function_value(a) < function_value(b);
    });

    save_iteration(file, iterations, points[0]);
    file.close();

    return points[0];
}

#endif
