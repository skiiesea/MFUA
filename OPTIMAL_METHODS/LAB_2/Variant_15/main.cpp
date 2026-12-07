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
        double time_ms;
        Point minimum;
        std::string file_name = "results/set_" + std::to_string(i + 1) + "_";

        std::cout << "Initial point " << i + 1 << ": ("
            << starts[i].x << "; " << starts[i].y << ")\n";

        auto start_time = std::chrono::steady_clock::now();
        minimum = coordinate_descent(starts[i], eps, iterations, file_name + "coordinate.csv");
        auto finish_time = std::chrono::steady_clock::now();
        time_ms = std::chrono::duration<double, std::milli>(finish_time - start_time).count();

        std::cout << "Coordinate descent\n";
        std::cout << "Minimum: (" << minimum.x << "; " << minimum.y << ")\n";
        std::cout << "Function value: " << function_value(minimum) << "\n";
        std::cout << "Iterations: " << iterations << "\n";
        std::cout << "Time: " << time_ms << " ms\n\n";

        results << "Coordinate descent," << i + 1 << ","
            << starts[i].x << "," << starts[i].y << ","
            << iterations << "," << time_ms << ","
            << minimum.x << "," << minimum.y << ","
            << function_value(minimum) << "\n";

        start_time = std::chrono::steady_clock::now();
        minimum = gauss_seidel(starts[i], eps, iterations, file_name + "gauss_seidel.csv");
        finish_time = std::chrono::steady_clock::now();
        time_ms = std::chrono::duration<double, std::milli>(finish_time - start_time).count();

        std::cout << "Gauss-Seidel method\n";
        std::cout << "Minimum: (" << minimum.x << "; " << minimum.y << ")\n";
        std::cout << "Function value: " << function_value(minimum) << "\n";
        std::cout << "Iterations: " << iterations << "\n";
        std::cout << "Time: " << time_ms << " ms\n\n";

        results << "Gauss-Seidel," << i + 1 << ","
            << starts[i].x << "," << starts[i].y << ","
            << iterations << "," << time_ms << ","
            << minimum.x << "," << minimum.y << ","
            << function_value(minimum) << "\n";

        start_time = std::chrono::steady_clock::now();
        minimum = nelder_mead(starts[i], eps, step, iterations, file_name + "nelder_mead.csv");
        finish_time = std::chrono::steady_clock::now();
        time_ms = std::chrono::duration<double, std::milli>(finish_time - start_time).count();

        std::cout << "Nelder-Mead method\n";
        std::cout << "Minimum: (" << minimum.x << "; " << minimum.y << ")\n";
        std::cout << "Function value: " << function_value(minimum) << "\n";
        std::cout << "Iterations: " << iterations << "\n";
        std::cout << "Time: " << time_ms << " ms\n\n";

        results << "Nelder-Mead," << i + 1 << ","
            << starts[i].x << "," << starts[i].y << ","
            << iterations << "," << time_ms << ","
            << minimum.x << "," << minimum.y << ","
            << function_value(minimum) << "\n";
    }

    results.close();

    std::cout << "All results were saved to the results folder.\n";

    return 0;
}
