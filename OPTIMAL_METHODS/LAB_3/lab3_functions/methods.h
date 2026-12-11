#pragma once
#include <vector>
#include <string>

struct Result
{
    double x1;
    double x2;
    double value;
    int iterations;
    double time_ms;
    std::vector<double> history;
};

double function15(double x1,double x2);
Result genetic_algorithm();
Result simulated_annealing();
Result hill_climbing();
void save_history(const std::string& filename,const std::vector<double>& history);