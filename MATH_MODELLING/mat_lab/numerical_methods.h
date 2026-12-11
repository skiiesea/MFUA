#pragma once
#include <functional>
#include <string>
#include <vector>

struct Task1Params {
    double a0, a1, a2, x0;
};

struct Task2Params {
    double A, alpha, beta, K0, L0, delta_L_pct;
};

struct Task3Params {
    double d0, d1, s0, s1, p0, p_low, p_high;
};

struct Task4Params {
    double alpha, beta, p1, p2, D, p1_inc_pct, D_inc_pct;
};

struct Task5Params {
    double a, e, b, f, g, c, h, k;
};

struct InputData {
    Task1Params t1;
    Task2Params t2;
    Task3Params t3;
    Task4Params t4;
    Task5Params t5;
};

struct ComparisonRow {
    std::string task;
    std::string metric;
    double analytic;
    double numeric;
    double abs_err;
    double rel_err_pct;
};

InputData load_input_data(const std::string& path);
void validate_input_data(const InputData& data);
double bisection_root(const std::function<double(double)>& f, double a, double b, double eps = 1e-6);
double central_diff(const std::function<double(double)>& f, double x, double h = 1e-5);
double golden_section_max(const std::function<double(double)>& f, double a, double b, double eps = 1e-6);
void solve_task1(const Task1Params& p, std::vector<ComparisonRow>& cmp);
void solve_task2(const Task2Params& p, std::vector<ComparisonRow>& cmp);
void solve_task3(const Task3Params& p, std::vector<ComparisonRow>& cmp);
void solve_task4(const Task4Params& p, std::vector<ComparisonRow>& cmp);
void solve_task5(const Task5Params& p, std::vector<ComparisonRow>& cmp);
void save_comparison_table(const std::string& path, const std::vector<ComparisonRow>& rows);
