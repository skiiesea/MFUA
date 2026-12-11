#include "numerical_methods.h"
#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>

static void add_comparison(std::vector<ComparisonRow>& rows, const std::string& task,
                           const std::string& metric, double analytic, double numeric) {
    double error = std::abs(analytic - numeric);
    double relative = std::abs(analytic) > 1e-12 ? error / std::abs(analytic) * 100.0 : 0.0;
    rows.push_back({task, metric, analytic, numeric, error, relative});
}

InputData load_input_data(const std::string& path) {
    std::ifstream in(path);
    if (!in.is_open()) throw std::runtime_error("Cannot open input.txt");

    InputData data{};
    bool has1 = false, has2 = false, has3 = false, has4 = false, has5 = false;
    std::string line;

    while (std::getline(in, line)) {
        if (line.empty() || line[0] == '#') continue;
        std::istringstream iss(line);
        std::string key;
        iss >> key;

        if (key == "task1_quadratic")
            has1 = static_cast<bool>(iss >> data.t1.a0 >> data.t1.a1 >> data.t1.a2 >> data.t1.x0);
        else if (key == "task2_cobb")
            has2 = static_cast<bool>(iss >> data.t2.A >> data.t2.alpha >> data.t2.beta
                                     >> data.t2.K0 >> data.t2.L0 >> data.t2.delta_L_pct);
        else if (key == "task3_linear")
            has3 = static_cast<bool>(iss >> data.t3.d0 >> data.t3.d1 >> data.t3.s0
                                     >> data.t3.s1 >> data.t3.p0 >> data.t3.p_low >> data.t3.p_high);
        else if (key == "task4_consumer")
            has4 = static_cast<bool>(iss >> data.t4.alpha >> data.t4.beta >> data.t4.p1
                                     >> data.t4.p2 >> data.t4.D >> data.t4.p1_inc_pct >> data.t4.D_inc_pct);
        else if (key == "task5_tornqvist")
            has5 = static_cast<bool>(iss >> data.t5.a >> data.t5.e >> data.t5.b >> data.t5.f
                                     >> data.t5.g >> data.t5.c >> data.t5.h >> data.t5.k);
    }

    if (!has1 || !has2 || !has3 || !has4 || !has5)
        throw std::runtime_error("Input file does not contain all five tasks");
    return data;
}

void validate_input_data(const InputData& d) {
    if (d.t1.a0 <= 0 || d.t1.a1 <= 0 || d.t1.a2 <= 0 || d.t1.x0 <= 0)
        throw std::invalid_argument("Task 1: parameters must be positive");
    if (d.t2.A <= 0 || d.t2.alpha <= 0 || d.t2.beta <= 0 || d.t2.K0 <= 0 || d.t2.L0 <= 0
        || d.t2.L0 * (1 + d.t2.delta_L_pct / 100.0) <= 0)
        throw std::invalid_argument("Task 2: invalid parameters");
    if (d.t3.d0 <= 0 || d.t3.d1 >= 0 || d.t3.s0 < 0 || d.t3.s1 <= 0
        || d.t3.p0 <= 0 || d.t3.p_low < 0 || d.t3.p_high <= d.t3.p_low
        || d.t3.d0 + d.t3.d1 * d.t3.p_low <= d.t3.s0 + d.t3.s1 * d.t3.p_low
        || d.t3.d0 + d.t3.d1 * d.t3.p_high >= d.t3.s0 + d.t3.s1 * d.t3.p_high)
        throw std::invalid_argument("Task 3: invalid market parameters or equilibrium interval");
    if (d.t4.alpha <= 0 || d.t4.beta <= 0 || d.t4.p1 <= 0 || d.t4.p2 <= 0 || d.t4.D <= 0
        || d.t4.p1_inc_pct <= -100 || d.t4.D_inc_pct <= -100)
        throw std::invalid_argument("Task 4: invalid parameters");
    if (d.t5.a <= 0 || d.t5.b <= d.t5.a || d.t5.c <= 0 || d.t5.e <= 0
        || d.t5.f <= 0 || d.t5.g <= 0 || d.t5.h <= 0 || d.t5.k <= 0
        || d.t5.f >= 240 || d.t5.h >= 240)
        throw std::invalid_argument("Task 5: invalid parameters; a < b is required");
}

double bisection_root(const std::function<double(double)>& f, double a, double b, double eps) {
    double fa = f(a), fb = f(b);
    if (fa * fb > 0) throw std::runtime_error("Bisection: no root in the interval");
    while (b - a > eps) {
        double mid = (a + b) / 2.0;
        double fm = f(mid);
        if (fa * fm <= 0) {
            b = mid;
            fb = fm;
        } else {
            a = mid;
            fa = fm;
        }
    }
    return (a + b) / 2.0;
}

double central_diff(const std::function<double(double)>& f, double x, double h) {
    return (f(x + h) - f(x - h)) / (2.0 * h);
}

double golden_section_max(const std::function<double(double)>& f, double a, double b, double eps) {
    const double ratio = (std::sqrt(5.0) - 1.0) / 2.0;
    double x1 = b - ratio * (b - a), x2 = a + ratio * (b - a);
    double f1 = f(x1), f2 = f(x2);
    while (b - a > eps) {
        if (f1 > f2) {
            b = x2; x2 = x1; f2 = f1;
            x1 = b - ratio * (b - a); f1 = f(x1);
        } else {
            a = x1; x1 = x2; f1 = f2;
            x2 = a + ratio * (b - a); f2 = f(x2);
        }
    }
    return (a + b) / 2.0;
}

void solve_task1(const Task1Params& p, std::vector<ComparisonRow>& cmp) {
    auto f = [p](double x) { return p.a0 + p.a1 * x - p.a2 * x * x; };
    auto derivative = [p](double x) { return p.a1 - 2.0 * p.a2 * x; };
    double y0 = f(p.x0);
    double dy = derivative(p.x0);
    double elasticity = dy * p.x0 / y0;
    double xmax = p.a1 / (2.0 * p.a2);

    std::cout << "\n=== Task 1: quadratic production function ===\n";
    std::cout << "y(x0) = " << y0 << ", y'(x0) = " << dy
              << ", elasticity = " << elasticity << "\n";
    std::cout << "Maximum is reached at x_max = " << xmax << "\n";
    for (double percent : {1.0, 5.0, 10.0}) {
        double delta = percent / 100.0;
        double exact = (f(p.x0 * (1.0 + delta)) - y0) / y0 * 100.0;
        std::cout << "Increase x by " << percent << "%: exact change = " << exact
                  << "%, elasticity estimate = " << elasticity * percent << "%\n";
    }

    std::ofstream out("tables/task1_convergence.csv");
    out << "delta,analytic,numeric,abs_error\n" << std::fixed << std::setprecision(8);
    for (double delta : {1e-1, 1e-2, 1e-3, 1e-4}) {
        double numeric = ((f(p.x0 * (1.0 + delta)) - y0) / y0) / delta;
        out << delta << "," << elasticity << "," << numeric << ","
            << std::abs(elasticity - numeric) << "\n";
    }
    add_comparison(cmp, "Task 1", "elasticity", elasticity,
                   central_diff(f, p.x0, 1e-5) * p.x0 / y0);
}

void solve_task2(const Task2Params& p, std::vector<ComparisonRow>& cmp) {
    auto f = [p](double K, double L) { return p.A * std::pow(K, p.alpha) * std::pow(L, p.beta); };
    double X0 = f(p.K0, p.L0);
    double avgK = X0 / p.K0, avgL = X0 / p.L0;
    double marginalK = p.alpha * avgK, marginalL = p.beta * avgL;
    double numericK = central_diff([&](double K) { return f(K, p.L0); }, p.K0);
    double numericL = central_diff([&](double L) { return f(p.K0, L); }, p.L0);
    double SK = (p.beta / p.alpha) * p.K0 / p.L0;
    double SL = 1.0 / SK;
    double Lnew = p.L0 * (1.0 + p.delta_L_pct / 100.0);
    double Knew = std::pow(X0 / (p.A * std::pow(Lnew, p.beta)), 1.0 / p.alpha);
    double exactChange = Knew - p.K0;
    double approximateChange = SK * std::abs(Lnew - p.L0);

    std::cout << "\n=== Task 2: Cobb-Douglas production function ===\n";
    std::cout << "X0 = " << X0 << ", alpha + beta = " << p.alpha + p.beta;
    if (p.alpha + p.beta > 1) std::cout << " (increasing returns)\n";
    else if (p.alpha + p.beta < 1) std::cout << " (decreasing returns)\n";
    else std::cout << " (constant returns)\n";
    std::cout << "X/K = " << avgK << ", dF/dK = " << marginalK << "\n";
    std::cout << "X/L = " << avgL << ", dF/dL = " << marginalL << "\n";
    std::cout << "S_K = " << SK << ", S_L = " << SL << ", K/L = " << p.K0 / p.L0 << "\n";
    std::cout << "Change in L = " << p.delta_L_pct << "%; exact change in K = "
              << exactChange << ", approximate = " << approximateChange << "\n";

    std::ofstream iso("tables/task2_isoquants.csv");
    iso << "L,K_08X0,K_X0,K_12X0\n" << std::fixed << std::setprecision(6);
    for (int i = 0; i <= 100; ++i) {
        double L = 0.4 * p.L0 + 1.7 * p.L0 * i / 100.0;
        double k08 = std::pow(0.8 * X0 / (p.A * std::pow(L, p.beta)), 1.0 / p.alpha);
        double k10 = std::pow(X0 / (p.A * std::pow(L, p.beta)), 1.0 / p.alpha);
        double k12 = std::pow(1.2 * X0 / (p.A * std::pow(L, p.beta)), 1.0 / p.alpha);
        iso << L << "," << k08 << "," << k10 << "," << k12 << "\n";
    }
    std::ofstream points("tables/task2_control_points.csv");
    points << "L,K\n" << std::fixed << std::setprecision(6);
    for (double mult : {0.5, 0.75, 1.0, 1.25, 1.5, 2.0}) {
        double L = mult * p.L0;
        double K = std::pow(X0 / (p.A * std::pow(L, p.beta)), 1.0 / p.alpha);
        points << L << "," << K << "\n";
    }
    add_comparison(cmp, "Task 2", "dF/dK", marginalK, numericK);
    add_comparison(cmp, "Task 2", "dF/dL", marginalL, numericL);
}

void solve_task3(const Task3Params& p, std::vector<ComparisonRow>& cmp) {
    auto demand = [p](double price) { return p.d0 + p.d1 * price; };
    auto supply = [p](double price) { return p.s0 + p.s1 * price; };
    auto revenue = [&](double price) { return price * demand(price); };
    double d0 = demand(p.p0), s0 = supply(p.p0);
    double demandElasticity = -p.p0 * p.d1 / d0;
    double supplyElasticity = p.p0 * p.s1 / s0;
    double pEq = bisection_root([&](double price) { return demand(price) - supply(price); },
                                p.p_low, p.p_high, 1e-6);
    double dEq = demand(pEq), sEq = supply(pEq);
    double edEq = -pEq * p.d1 / dEq, esEq = pEq * p.s1 / sEq;
    double pMax = -p.d0 / (2.0 * p.d1);
    double wMax = revenue(pMax);

    std::cout << "\n=== Task 3: demand, supply and revenue ===\n";
    std::cout << "d(p0) = " << d0 << ", s(p0) = " << s0
              << ", demand elasticity = " << demandElasticity
              << ", supply elasticity = " << supplyElasticity << "\n";
    std::cout << "Revenue at p0 = " << revenue(p.p0)
              << ", marginal revenue = " << p.d0 + 2.0 * p.d1 * p.p0 << "\n";
    std::cout << "Maximum revenue: p = " << pMax << ", Wmax = " << wMax << "\n";
    std::cout << "Equilibrium: p = " << pEq << ", demand = " << dEq
              << ", supply = " << sEq << "\n";
    std::cout << "Elasticities at equilibrium: demand = " << edEq
              << ", supply = " << esEq << "\n";

    std::ofstream out("tables/task3_market.csv");
    out << "p,demand,supply,revenue\n" << std::fixed << std::setprecision(6);
    for (int i = 0; i <= 120; ++i) {
        double price = p.p_low + (p.p_high - p.p_low) * i / 120.0;
        out << price << "," << demand(price) << "," << supply(price) << ","
            << revenue(price) << "\n";
    }
    add_comparison(cmp, "Task 3", "equilibrium price", pEq,
                   (p.d0 - p.s0) / (p.s1 - p.d1));
    add_comparison(cmp, "Task 3", "demand elasticity", demandElasticity,
                   -central_diff(demand, p.p0) * p.p0 / d0);
    add_comparison(cmp, "Task 3", "supply elasticity", supplyElasticity,
                   central_diff(supply, p.p0) * p.p0 / s0);
}

void solve_task4(const Task4Params& p, std::vector<ComparisonRow>& cmp) {
    auto utility = [p](double x1, double x2) {
        return std::pow(x1, p.alpha) * std::pow(x2, p.beta);
    };
    double x1 = p.alpha / (p.alpha + p.beta) * p.D / p.p1;
    double x2 = p.beta / (p.alpha + p.beta) * p.D / p.p2;
    double u = utility(x1, x2);
    double lambda = p.alpha * std::pow(x1, p.alpha - 1.0) * std::pow(x2, p.beta) / p.p1;

    auto alongBudget = [&](double value) {
        double other = (p.D - p.p1 * value) / p.p2;
        if (value <= 0 || other <= 0) return 0.0;
        return utility(value, other);
    };
    double x1num = golden_section_max(alongBudget, 1e-6, p.D / p.p1 - 1e-6, 1e-6);
    double x2num = (p.D - p.p1 * x1num) / p.p2;
    double p1new = p.p1 * (1.0 + p.p1_inc_pct / 100.0);
    double Dnew = p.D * (1.0 + p.D_inc_pct / 100.0);
    double x1new = p.alpha / (p.alpha + p.beta) * Dnew / p1new;
    double x2new = p.beta / (p.alpha + p.beta) * Dnew / p.p2;
    double unew = utility(x1new, x2new);

    std::cout << "\n=== Task 4: consumer choice ===\n";
    std::cout << "Optimal basket: x1 = " << x1 << ", x2 = " << x2
              << ", utility = " << u << ", lambda = " << lambda << "\n";
    std::cout << "Numerical optimum: x1 = " << x1num << ", x2 = " << x2num << "\n";
    std::cout << "After price/income change: x1 = " << x1new << " ("
              << (x1new / x1 - 1.0) * 100.0 << "%), x2 = " << x2new << " ("
              << (x2new / x2 - 1.0) * 100.0 << "%), utility = " << unew << " ("
              << (unew / u - 1.0) * 100.0 << "%)\n";

    std::ofstream budget("tables/task4_consumer.csv");
    budget << "x1,budget_x2,indiff_07u,indiff_u,indiff_13u\n" << std::fixed << std::setprecision(6);
    double maxX1 = p.D / p.p1;
    for (int i = 1; i <= 150; ++i) {
        double value = maxX1 * i / 150.0;
        double budgetX2 = std::max(0.0, (p.D - p.p1 * value) / p.p2);
        double curve07 = std::pow(0.7 * u / std::pow(value, p.alpha), 1.0 / p.beta);
        double curve10 = std::pow(u / std::pow(value, p.alpha), 1.0 / p.beta);
        double curve13 = std::pow(1.3 * u / std::pow(value, p.alpha), 1.0 / p.beta);
        budget << value << "," << budgetX2 << "," << curve07 << "," << curve10
               << "," << curve13 << "\n";
    }
    std::ofstream engel("tables/task4_engel.csv");
    engel << "income,x1\n" << std::fixed << std::setprecision(6);
    for (int i = 1; i <= 40; ++i) {
        double income = p.D * 0.2 + p.D * 2.0 * i / 40.0;
        engel << income << "," << p.alpha / (p.alpha + p.beta) * income / p.p1 << "\n";
    }
    add_comparison(cmp, "Task 4", "x1 optimum", x1, x1num);
    add_comparison(cmp, "Task 4", "x2 optimum", x2, x2num);
}

void solve_task5(const Task5Params& p, std::vector<ComparisonRow>& cmp) {
    auto y1 = [p](double D) { return p.a * D / (D + p.e); };
    auto y2 = [p](double D) { return D > p.f ? p.b * (D - p.f) / (D + p.g) : 0.0; };
    auto y3 = [p](double D) { return D > p.h ? p.c * D * (D - p.h) / (D + p.k) : 0.0; };
    auto e1 = [p](double D) { return p.e / (D + p.e); };
    auto e2 = [p](double D) { return (p.f + p.g) * D / ((D + p.g) * (D - p.f)); };
    auto e3 = [p](double D) { return 1.0 + D * (p.h + p.k) / ((D - p.h) * (D + p.k)); };

    std::cout << "\n=== Task 5: Tornqvist demand functions ===\n";
    for (double D : {120.0, 180.0, 240.0}) {
        std::cout << "D = " << D << ": y1 = " << y1(D) << ", y2 = " << y2(D)
                  << ", y3 = " << y3(D) << "; E1 = " << e1(D)
                  << ", E2 = " << e2(D) << ", E3 = " << e3(D) << "\n";
        if (D == 120.0 || D == 240.0) {
            double total = y1(D) + y2(D) + y3(D);
            std::cout << "Shares: " << y1(D) / total * 100.0 << "%, "
                      << y2(D) / total * 100.0 << "%, " << y3(D) / total * 100.0 << "%\n";
        }
    }

    std::ofstream out("tables/task5_tornqvist.csv");
    out << "D,y1,y2,y3,E1,E2,E3\n" << std::fixed << std::setprecision(6);
    for (int D = 20; D <= 240; D += 20) {
        double income = D;
        out << income << "," << y1(income) << "," << y2(income) << "," << y3(income)
            << "," << e1(income) << "," << (income > p.f ? e2(income) : 0.0)
            << "," << (income > p.h ? e3(income) : 0.0) << "\n";
    }
    add_comparison(cmp, "Task 5", "E1 at D=120", e1(120), central_diff(y1, 120.0) * 120.0 / y1(120));
    add_comparison(cmp, "Task 5", "E2 at D=120", e2(120), central_diff(y2, 120.0) * 120.0 / y2(120));
    add_comparison(cmp, "Task 5", "E3 at D=120", e3(120), central_diff(y3, 120.0) * 120.0 / y3(120));
}

void save_comparison_table(const std::string& path, const std::vector<ComparisonRow>& rows) {
    std::ofstream out(path);
    out << "task,metric,analytic,numeric,abs_error,relative_error_percent\n";
    out << std::fixed << std::setprecision(8);
    std::cout << "\n=== Comparison table ===\n";
    for (const auto& row : rows) {
        out << row.task << "," << row.metric << "," << row.analytic << ","
            << row.numeric << "," << row.abs_err << "," << row.rel_err_pct << "\n";
        std::cout << row.task << " | " << row.metric << " | error = "
                  << row.abs_err << " (" << row.rel_err_pct << "%)\n";
    }
}
