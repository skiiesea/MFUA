#include <iostream>
#include <iomanip>
#include <vector>
#include <array>
#include <cmath>
#include <fstream>
#include <string>
#include <algorithm>
#include <chrono>

using namespace std;

struct Point {
    double x, y;
};

struct Result {
    string method;
    Point point;
    double value;
    int iterations;
    double time_ms;
};

double function_value(Point p) {
    double x = p.x;
    double y = p.y;
    return (4.0 - 2.1 * x * x + pow(x, 4) / 3.0) * x * x
        + x * y + (-4.0 + 4.0 * y * y) * y * y;
}

// Golden section search on one coordinate.
double golden_search(Point p, int coordinate, double left, double right, double eps) {
    const double ratio = (sqrt(5.0) - 1.0) / 2.0;
    double a = left;
    double b = right;
    double c = b - ratio * (b - a);
    double d = a + ratio * (b - a);
    Point pc = p, pd = p;
    if (coordinate == 0) { pc.x = c; pd.x = d; }
    else { pc.y = c; pd.y = d; }
    double fc = function_value(pc);
    double fd = function_value(pd);

    while (b - a > eps) {
        if (fc < fd) {
            b = d;
            d = c;
            fd = fc;
            c = b - ratio * (b - a);
            pc = p;
            if (coordinate == 0) pc.x = c;
            else pc.y = c;
            fc = function_value(pc);
        } else {
            a = c;
            c = d;
            fc = fd;
            d = a + ratio * (b - a);
            pd = p;
            if (coordinate == 0) pd.x = d;
            else pd.y = d;
            fd = function_value(pd);
        }
    }
    return (a + b) / 2.0;
}

// Both new coordinates are found using the old point.
Result coordinate_descent(Point start, double eps, const string& file_name) {
    auto begin = chrono::high_resolution_clock::now();
    Point current = start;
    ofstream csv(file_name);
    csv << "iteration,x1,x2,f\n";
    csv << 0 << ',' << current.x << ',' << current.y << ',' << function_value(current) << '\n';

    int iteration = 0;
    for (; iteration < 10000; ++iteration) {
        Point old = current;
        Point next_x = old;
        next_x.x = golden_search(old, 0, old.x - 0.5, old.x + 0.5, eps / 10.0);
        Point next_y = old;
        next_y.y = golden_search(old, 1, old.y - 0.5, old.y + 0.5, eps / 10.0);
        current.x = next_x.x;
        current.y = next_y.y;

        csv << iteration + 1 << ',' << current.x << ',' << current.y << ',' << function_value(current) << '\n';
        if (hypot(current.x - old.x, current.y - old.y) < eps) {
            ++iteration;
            break;
        }
    }

    csv.close();
    auto end = chrono::high_resolution_clock::now();
    double ms = chrono::duration<double, milli>(end - begin).count();
    return {"Покоординатный спуск", current, function_value(current), iteration, ms};
}

// The new x coordinate is used immediately when y is minimized.
Result gauss_seidel(Point start, double eps, const string& file_name) {
    auto begin = chrono::high_resolution_clock::now();
    Point current = start;
    ofstream csv(file_name);
    csv << "iteration,x1,x2,f\n";
    csv << 0 << ',' << current.x << ',' << current.y << ',' << function_value(current) << '\n';

    int iteration = 0;
    for (; iteration < 10000; ++iteration) {
        Point old = current;
        current.x = golden_search(current, 0, current.x - 0.5, current.x + 0.5, eps / 10.0);
        current.y = golden_search(current, 1, current.y - 0.5, current.y + 0.5, eps / 10.0);
        csv << iteration + 1 << ',' << current.x << ',' << current.y << ',' << function_value(current) << '\n';

        if (hypot(current.x - old.x, current.y - old.y) < eps) {
            ++iteration;
            break;
        }
    }

    csv.close();
    auto end = chrono::high_resolution_clock::now();
    double ms = chrono::duration<double, milli>(end - begin).count();
    return {"Гаусс — Зейдель", current, function_value(current), iteration, ms};
}

Result nelder_mead(Point start, double eps, double step, const string& file_name) {
    auto begin = chrono::high_resolution_clock::now();
    array<Point, 3> p = {{{start.x, start.y}, {start.x + step, start.y}, {start.x, start.y + step}}};
    ofstream csv(file_name);
    csv << "iteration,x1,x2,f\n";

    int iteration = 0;
    for (; iteration < 10000; ++iteration) {
        sort(p.begin(), p.end(), [](Point a, Point b) {
            return function_value(a) < function_value(b);
        });
        csv << iteration << ',' << p[0].x << ',' << p[0].y << ',' << function_value(p[0]) << '\n';

        double diameter = max({
            hypot(p[0].x - p[1].x, p[0].y - p[1].y),
            hypot(p[0].x - p[2].x, p[0].y - p[2].y),
            hypot(p[1].x - p[2].x, p[1].y - p[2].y)
        });
        double spread = max({
            abs(function_value(p[0]) - function_value(p[1])),
            abs(function_value(p[0]) - function_value(p[2]))
        });

        if (diameter < eps && spread < eps) break;

        Point center = {(p[0].x + p[1].x) / 2.0, (p[0].y + p[1].y) / 2.0};
        Point reflected = {
            center.x + (center.x - p[2].x),
            center.y + (center.y - p[2].y)
        };

        if (function_value(reflected) < function_value(p[0])) {
            Point expanded = {
                center.x + 2.0 * (reflected.x - center.x),
                center.y + 2.0 * (reflected.y - center.y)
            };
            p[2] = function_value(expanded) < function_value(reflected) ? expanded : reflected;
        } else if (function_value(reflected) < function_value(p[1])) {
            p[2] = reflected;
        } else {
            Point contracted;
            if (function_value(reflected) < function_value(p[2])) {
                contracted = {
                    center.x + 0.5 * (reflected.x - center.x),
                    center.y + 0.5 * (reflected.y - center.y)
                };
            } else {
                contracted = {
                    center.x + 0.5 * (p[2].x - center.x),
                    center.y + 0.5 * (p[2].y - center.y)
                };
            }

            if (function_value(contracted) < min(function_value(p[2]), function_value(reflected))) {
                p[2] = contracted;
            } else {
                p[1] = {
                    p[0].x + 0.5 * (p[1].x - p[0].x),
                    p[0].y + 0.5 * (p[1].y - p[0].y)
                };
                p[2] = {
                    p[0].x + 0.5 * (p[2].x - p[0].x),
                    p[0].y + 0.5 * (p[2].y - p[0].y)
                };
            }
        }
    }

    sort(p.begin(), p.end(), [](Point a, Point b) {
        return function_value(a) < function_value(b);
    });
    csv << iteration << ',' << p[0].x << ',' << p[0].y << ',' << function_value(p[0]) << '\n';
    csv.close();

    auto end = chrono::high_resolution_clock::now();
    double ms = chrono::duration<double, milli>(end - begin).count();
    return {"Нелдер — Мид", p[0], function_value(p[0]), iteration, ms};
}

int main() {
    cout << fixed << setprecision(8);
    const double eps = 0.0001;
    vector<Point> starts = {
        {0.2, -0.6},
        {-0.2, 0.6},
        {0.5, -0.5},
        {-0.5, 0.5},
        {0.0, -0.5}
    };

    ofstream results("results.csv");
    results << "method,parameter_set,start_x1,start_x2,iterations,time_ms,x1,x2,f\n";

    for (int i = 0; i < (int)starts.size(); ++i) {
        string prefix = "set_" + to_string(i + 1) + "_";
        Result a = coordinate_descent(starts[i], eps, prefix + "coordinate.csv");
        Result b = gauss_seidel(starts[i], eps, prefix + "gauss_seidel.csv");
        Result c = nelder_mead(starts[i], eps, 0.5, prefix + "nelder_mead.csv");
        vector<Result> all = {a, b, c};

        for (const Result& r : all) {
            results << r.method << ',' << i + 1 << ',' << starts[i].x << ',' << starts[i].y << ','
                << r.iterations << ',' << r.time_ms << ',' << r.point.x << ',' << r.point.y << ',' << r.value << '\n';
            cout << r.method << " | набор " << i + 1 << " | x = (" << r.point.x << ", " << r.point.y
                << ") | f(x) = " << r.value << " | итерации: " << r.iterations << '\n';
        }
    }

    results.close();
    cout << "\nТаблица результатов сохранена в results.csv. Таблицы итераций сохранены в отдельных CSV-файлах.\n";
    return 0;
}
