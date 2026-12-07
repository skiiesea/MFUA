#include <iostream>
#include <iomanip>
#include <fstream>
#include <chrono>
#include <string>

#include "functions.h"
#include "formulas.h"

using namespace std;

int main() {
    const double eps = 0.0001;
    const double step = 0.5;

    Point starts[5] = {
        {0.2, -0.6},
        {-0.2, 0.6},
        {0.5, -0.5},
        {-0.5, 0.5},
        {0.0, -0.5}
    };

    ofstream results("results.csv");
    results << "method,set,x_start,y_start,iterations,time_ms,x,y,f\n";

    cout << fixed << setprecision(6);
    cout << "Лабораторная работа №2. Вариант №15\n";
    cout << "Точность: " << eps << "\n\n";

    for (int i = 0; i < 5; i++) {
        int iterations = 0;
        double time_ms = 0;
        Point minimum;
        string name = "set_" + to_string(i + 1) + "_";

        auto start_time = chrono::steady_clock::now();
        minimum = coordinate_descent(starts[i], eps, iterations, name + "coordinate.csv");
        auto finish_time = chrono::steady_clock::now();
        time_ms = chrono::duration<double, milli>(finish_time - start_time).count();

        results << "Покоординатный спуск," << i + 1 << ","
            << starts[i].x << "," << starts[i].y << ","
            << iterations << "," << time_ms << ","
            << minimum.x << "," << minimum.y << "," << function_value(minimum) << "\n";

        cout << "Покоординатный спуск, набор " << i + 1 << "\n";
        cout << "Точка: (" << minimum.x << "; " << minimum.y << ")\n";
        cout << "Значение функции: " << function_value(minimum) << "\n";
        cout << "Итераций: " << iterations << "\n";
        cout << "Время: " << time_ms << " мс\n\n";

        start_time = chrono::steady_clock::now();
        minimum = gauss_seidel(starts[i], eps, iterations, name + "gauss_seidel.csv");
        finish_time = chrono::steady_clock::now();
        time_ms = chrono::duration<double, milli>(finish_time - start_time).count();

        results << "Гаусса — Зейделя," << i + 1 << ","
            << starts[i].x << "," << starts[i].y << ","
            << iterations << "," << time_ms << ","
            << minimum.x << "," << minimum.y << "," << function_value(minimum) << "\n";

        cout << "Метод Гаусса — Зейделя, набор " << i + 1 << "\n";
        cout << "Точка: (" << minimum.x << "; " << minimum.y << ")\n";
        cout << "Значение функции: " << function_value(minimum) << "\n";
        cout << "Итераций: " << iterations << "\n";
        cout << "Время: " << time_ms << " мс\n\n";

        start_time = chrono::steady_clock::now();
        minimum = nelder_mead(starts[i], eps, step, iterations, name + "nelder_mead.csv");
        finish_time = chrono::steady_clock::now();
        time_ms = chrono::duration<double, milli>(finish_time - start_time).count();

        results << "Нелдера — Мида," << i + 1 << ","
            << starts[i].x << "," << starts[i].y << ","
            << iterations << "," << time_ms << ","
            << minimum.x << "," << minimum.y << "," << function_value(minimum) << "\n";

        cout << "Метод Нелдера — Мида, набор " << i + 1 << "\n";
        cout << "Точка: (" << minimum.x << "; " << minimum.y << ")\n";
        cout << "Значение функции: " << function_value(minimum) << "\n";
        cout << "Итераций: " << iterations << "\n";
        cout << "Время: " << time_ms << " мс\n\n";
    }

    results.close();

    return 0;
}
