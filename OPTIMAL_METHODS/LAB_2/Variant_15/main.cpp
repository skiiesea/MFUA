#include <iostream>
#include <iomanip>
#include <vector>
#include <array>
#include <cmath>
#include <fstream>
#include <string>
#include <algorithm>
#include <chrono>
#include <clocale>

#include "functions.h"
#include "formulas.h"

using namespace std;

double golden_search(Point point, int coordinate, double left, double right, double eps) {
    const double ratio = (sqrt(5.0) - 1.0) / 2.0;

    double a = left;
    double b = right;
    double c = b - ratio * (b - a);
    double d = a + ratio * (b - a);

    Point point_c = point;
    Point point_d = point;

    if (coordinate == 0) {
        point_c.x = c;
        point_d.x = d;
    } else {
        point_c.y = c;
        point_d.y = d;
    }

    double fc = function_value(point_c);
    double fd = function_value(point_d);

    while (b - a > eps) {
        if (fc < fd) {
            b = d;
            d = c;
            fd = fc;
            c = b - ratio * (b - a);

            point_c = point;
            if (coordinate == 0) {
                point_c.x = c;
            } else {
                point_c.y = c;
            }
            fc = function_value(point_c);
        } else {
            a = c;
            c = d;
            fc = fd;
            d = a + ratio * (b - a);

            point_d = point;
            if (coordinate == 0) {
                point_d.x = d;
            } else {
                point_d.y = d;
            }
            fd = function_value(point_d);
        }
    }

    return (a + b) / 2.0;
}

void save_iteration(ofstream& file, int iteration, Point point) {
    file << iteration << ','
         << point.x << ','
         << point.y << ','
         << function_value(point) << '\n';
}

Point coordinate_descent(Point start, double eps, int& iterations, double& time_ms, const string& file_name) {
    auto begin = chrono::high_resolution_clock::now();

    Point current = start;
    ofstream file(file_name);
    file << "iteration,x1,x2,f\n";
    save_iteration(file, 0, current);

    iterations = 0;

    for (int i = 0; i < 10000; ++i) {
        Point old = current;
        Point next = old;

        next.x = golden_search(old, 0, old.x - 0.5, old.x + 0.5, eps / 10.0);
        next.y = golden_search(old, 1, old.y - 0.5, old.y + 0.5, eps / 10.0);

        current = next;
        iterations = i + 1;
        save_iteration(file, iterations, current);

        if (hypot(current.x - old.x, current.y - old.y) < eps) {
            break;
        }
    }

    file.close();

    auto end = chrono::high_resolution_clock::now();
    time_ms = chrono::duration<double, milli>(end - begin).count();

    return current;
}

Point gauss_seidel(Point start, double eps, int& iterations, double& time_ms, const string& file_name) {
    auto begin = chrono::high_resolution_clock::now();

    Point current = start;
    ofstream file(file_name);
    file << "iteration,x,y,function\n";
    save_iteration(file, 0, current);

    iterations = 0;

    for (int i = 0; i < 10000; ++i) {
        Point old = current;

        current.x = golden_search(current, 0, current.x - 0.5, current.x + 0.5, eps / 10.0);
        current.y = golden_search(current, 1, current.y - 0.5, current.y + 0.5, eps / 10.0);

        iterations = i + 1;
        save_iteration(file, iterations, current);

        if (hypot(current.x - old.x, current.y - old.y) < eps) {
            break;
        }
    }

    file.close();

    auto end = chrono::high_resolution_clock::now();
    time_ms = chrono::duration<double, milli>(end - begin).count();

    return current;
}

Point nelder_mead(Point start, double eps, double step, int& iterations, double& time_ms, const string& file_name) {
    auto begin = chrono::high_resolution_clock::now();

    array<Point, 3> points = {{
        {start.x, start.y},
        {start.x + step, start.y},
        {start.x, start.y + step}
    }};

    ofstream file(file_name);
    file << "iteration,x,y,function\n";

    iterations = 0;

    for (int i = 0; i < 10000; ++i) {
        sort(points.begin(), points.end(), [](Point a, Point b) {
            return function_value(a) < function_value(b);
        });

        Point best = points[0];
        save_iteration(file, i, best);

        double diameter = max({
            hypot(points[0].x - points[1].x, points[0].y - points[1].y),
            hypot(points[0].x - points[2].x, points[0].y - points[2].y),
            hypot(points[1].x - points[2].x, points[1].y - points[2].y)
        });

        double difference = max(
            abs(function_value(points[0]) - function_value(points[1])),
            abs(function_value(points[0]) - function_value(points[2]))
        );

        if (diameter < eps && difference < eps) {
            iterations = i;
            break;
        }

        Point center = {
            (points[0].x + points[1].x) / 2.0,
            (points[0].y + points[1].y) / 2.0
        };

        Point reflected = {
            2.0 * center.x - points[2].x,
            2.0 * center.y - points[2].y
        };

        double reflected_value = function_value(reflected);
        double best_value = function_value(points[0]);
        double middle_value = function_value(points[1]);
        double worst_value = function_value(points[2]);

        if (reflected_value < best_value) {
            Point expanded = {
                center.x + 2.0 * (reflected.x - center.x),
                center.y + 2.0 * (reflected.y - center.y)
            };

            if (function_value(expanded) < reflected_value) {
                points[2] = expanded;
            } else {
                points[2] = reflected;
            }
        } else if (reflected_value < middle_value) {
            points[2] = reflected;
        } else {
            Point contracted;

            if (reflected_value < worst_value) {
                contracted = {
                    center.x + 0.5 * (reflected.x - center.x),
                    center.y + 0.5 * (reflected.y - center.y)
                };

                if (function_value(contracted) <= reflected_value) {
                    points[2] = contracted;
                } else {
                    points[1] = {
                        points[0].x + 0.5 * (points[1].x - points[0].x),
                        points[0].y + 0.5 * (points[1].y - points[0].y)
                    };
                    points[2] = {
                        points[0].x + 0.5 * (points[2].x - points[0].x),
                        points[0].y + 0.5 * (points[2].y - points[0].y)
                    };
                }
            } else {
                contracted = {
                    center.x + 0.5 * (points[2].x - center.x),
                    center.y + 0.5 * (points[2].y - center.y)
                };

                if (function_value(contracted) < worst_value) {
                    points[2] = contracted;
                } else {
                    points[1] = {
                        points[0].x + 0.5 * (points[1].x - points[0].x),
                        points[0].y + 0.5 * (points[1].y - points[0].y)
                    };
                    points[2] = {
                        points[0].x + 0.5 * (points[2].x - points[0].x),
                        points[0].y + 0.5 * (points[2].y - points[0].y)
                    };
                }
            }
        }

        iterations = i + 1;
    }

    sort(points.begin(), points.end(), [](Point a, Point b) {
        return function_value(a) < function_value(b);
    });

    save_iteration(file, iterations, points[0]);
    file.close();

    auto end = chrono::high_resolution_clock::now();
    time_ms = chrono::duration<double, milli>(end - begin).count();

    return points[0];
}

int main() {
    setlocale(LC_ALL, "Russian");
    cout << fixed << setprecision(6);

    const double eps = 0.0001;
    const double step = 0.5;

    vector<Point> starts = {
        {0.2, -0.6},
        {-0.2, 0.6},
        {0.5, -0.5},
        {-0.5, 0.5},
        {0.0, -0.5}
    };

    ofstream results("results.csv");
    results << "method,parameter_set,start_x1,start_x2,iterations,time_ms,x1,x2,f\n";

    cout << "Лабораторная работа №2. Вариант №15\n";
    cout << "Точность: " << eps << "\n\n";

    for (int i = 0; i < static_cast<int>(starts.size()); ++i) {
        int iterations = 0;
        double time_ms = 0.0;
        Point minimum;

        string prefix = "set_" + to_string(i + 1) + "_";

        minimum = coordinate_descent(starts[i], eps, iterations, time_ms, prefix + "coordinate.csv");
        results << "Покоординатный спуск," << i + 1 << ','
                << starts[i].x << ',' << starts[i].y << ','
                << iterations << ',' << time_ms << ','
                << minimum.x << ',' << minimum.y << ','
                << function_value(minimum) << '\n';

        cout << "Покоординатный спуск, набор " << i + 1
             << ": x = (" << minimum.x << "; " << minimum.y << ")"
             << ", f(x,y) = " << function_value(minimum)
             << ", итераций: " << iterations << '\n';

        minimum = gauss_seidel(starts[i], eps, iterations, time_ms, prefix + "gauss_seidel.csv");
        results << "Гаусса — Зейделя," << i + 1 << ','
                << starts[i].x << ',' << starts[i].y << ','
                << iterations << ',' << time_ms << ','
                << minimum.x << ',' << minimum.y << ','
                << function_value(minimum) << '\n';

        cout << "Гаусса — Зейделя, набор " << i + 1
             << ": x = (" << minimum.x << "; " << minimum.y << ")"
             << ", f(x,y) = " << function_value(minimum)
             << ", итераций: " << iterations << '\n';

        minimum = nelder_mead(starts[i], eps, step, iterations, time_ms, prefix + "nelder_mead.csv");
        results << "Нелдера — Мида," << i + 1 << ','
                << starts[i].x << ',' << starts[i].y << ','
                << iterations << ',' << time_ms << ','
                << minimum.x << ',' << minimum.y << ','
                << function_value(minimum) << '\n';

        cout << "Нелдера — Мида, набор " << i + 1
             << ": x = (" << minimum.x << "; " << minimum.y << ")"
             << ", f(x,y) = " << function_value(minimum)
             << ", итераций: " << iterations << "\n\n";
    }

    results.close();

    cout << "Таблица результатов сохранена в results.csv.\n";
    cout << "Таблицы итераций сохранены в отдельных CSV-файлах.\n";

    return 0;
}
