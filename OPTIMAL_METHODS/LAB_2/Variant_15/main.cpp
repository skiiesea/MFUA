#include <iostream>
#include <iomanip>
#include <fstream>
#include <chrono>
#include <string>
#include <filesystem>

#include "functions.h"
#include "formulas.h"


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

    std::filesystem::create_directories("results");

    std::ofstream results("results/results.csv");
    results << "method,set,x_start,y_start,iterations,time_ms,x,y,f\n";

    std::cout << std::fixed << std::setprecision(6);
    std::cout << "Laboratory work No. 2. Variant No. 15\n";
    std::cout << "Accuracy: " << eps << "\n\n";

    for (int i = 0; i < 5; i++) {
        int iterations = 0;
        double time_ms = 0;
        Point minimum;
        std::string name = "set_" + std::to_string(i + 1) + "_";

        auto start_time = std::chrono::steady_clock::now();
        minimum = coordinate_descent(starts[i], eps, iterations, "results/" + name + "coordinate.csv");
        auto finish_time = std::chrono::steady_clock::now();
        time_ms = std::chrono::duration<double, std::milli>(finish_time - start_time).count();

        results << "Coordinate descent," << i + 1 << ","
            << starts[i].x << "," << starts[i].y << ","
            << iterations << "," << time_ms << ","
            << minimum.x << "," << minimum.y << "," << function_value(minimum) << "\n";

        std::cout << "Coordinate descent, set " << i + 1 << "\n";
        std::cout << "Point: (" << minimum.x << "; " << minimum.y << ")\n";
        std::cout << "Function value: " << function_value(minimum) << "\n";
        std::cout << "Iterations: " << iterations << "\n";
        std::cout << "Time: " << time_ms << " ms\n\n";

        start_time = std::chrono::steady_clock::now();
        minimum = gauss_seidel(starts[i], eps, iterations, "results/" + name + "gauss_seidel.csv");
        finish_time = std::chrono::steady_clock::now();
        time_ms = std::chrono::duration<double, std::milli>(finish_time - start_time).count();

        results << "Gauss-Seidel," << i + 1 << ","
            << starts[i].x << "," << starts[i].y << ","
            << iterations << "," << time_ms << ","
            << minimum.x << "," << minimum.y << "," << function_value(minimum) << "\n";

        std::cout << "Method Gauss-Seidel, set " << i + 1 << "\n";
        std::cout << "Point: (" << minimum.x << "; " << minimum.y << ")\n";
        std::cout << "Function value: " << function_value(minimum) << "\n";
        std::cout << "Iterations: " << iterations << "\n";
        std::cout << "Time: " << time_ms << " ms\n\n";

        start_time = std::chrono::steady_clock::now();
        minimum = nelder_mead(starts[i], eps, step, iterations, "results/" + name + "nelder_mead.csv");
        finish_time = std::chrono::steady_clock::now();
        time_ms = std::chrono::duration<double, std::milli>(finish_time - start_time).count();

        results << "Nelder-Mead," << i + 1 << ","
            << starts[i].x << "," << starts[i].y << ","
            << iterations << "," << time_ms << ","
            << minimum.x << "," << minimum.y << "," << function_value(minimum) << "\n";

        std::cout << "Method Nelder-Mead, set " << i + 1 << "\n";
        std::cout << "Point: (" << minimum.x << "; " << minimum.y << ")\n";
        std::cout << "Function value: " << function_value(minimum) << "\n";
        std::cout << "Iterations: " << iterations << "\n";
        std::cout << "Time: " << time_ms << " ms\n\n";
    }

    results.close();

    return 0;
}
