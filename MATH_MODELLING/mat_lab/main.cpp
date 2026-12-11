#include <filesystem>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include "numerical_methods.h"

int main() {
    try {
        std::cout << std::fixed << std::setprecision(4);
        std::filesystem::create_directories("tables");

        InputData data = load_input_data("input.txt");
        validate_input_data(data);

        std::vector<ComparisonRow> comparison;
        solve_task1(data.t1, comparison);
        solve_task2(data.t2, comparison);
        solve_task3(data.t3, comparison);
        solve_task4(data.t4, comparison);
        solve_task5(data.t5, comparison);

        save_comparison_table("tables/comparison_table.csv", comparison);
        return 0;
    } catch (const std::exception& ex) {
        std::cerr << "Error: " << ex.what() << "\n";
        return 1;
    }
}
