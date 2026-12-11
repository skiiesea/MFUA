#include "numerical_methods.h"
#include <algorithm>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <stdexcept>

static void add_comparison(std::vector<ComparisonRow>& cmp,
                           const std::string& task,
                           const std::string& metric,
                           double analytic,
                           double numeric) {
    double abs_err = std::abs(analytic - numeric);
    double rel_err = (std::abs(analytic) > 1e-12) ? (abs_err / std::abs(analytic) * 100.0) : 0.0;
    cmp.push_back({task, metric, analytic, numeric, abs_err, rel_err});
}

InputData load_input_data(const std::string& path) {
    std::ifstream in(path);
    if (!in.is_open()) {
        throw std::runtime_error("Cannot open input file: " + path);
    }

    InputData data{};
    bool has1 = false, has2 = false, has3 = false, has4 = false, has5 = false;
    std::string line;
    while (std::getline(in, line)) {
        if (line.empty() || line[0] == '#') {
            continue;
        }
        std::istringstream iss(line);
        std::string key;
        if (!(iss >> key)) {
            continue;
        }
        if (key == "task1_quadratic") {
            if (iss >> data.t1.a0 >> data.t1.a1 >> data.t1.a2 >> data.t1.x0) has1 = true;
        } else if (key == "task2_cobb") {
            if (iss >> data.t2.A >> data.t2.alpha >> data.t2.beta >> data.t2.K0 >> data.t2.L0 >> data.t2.delta_L_pct) has2 = true;
        } else if (key == "task3_market") {
            if (iss >> data.t3.d0 >> data.t3.d1 >> data.t3.s0 >> data.t3.s1 >> data.t3.p0 >> data.t3.p_low >> data.t3.p_high) has3 = true;
        } else if (key == "task4_consumer") {
            if (iss >> data.t4.alpha >> data.t4.beta >> data.t4.p1 >> data.t4.p2 >> data.t4.D >> data.t4.p1_inc_pct >> data.t4.D_inc_pct) has4 = true;
        } else if (key == "task5_tornqvist") {
            if (iss >> data.t5.a >> data.t5.e >> data.t5.b >> data.t5.f >> data.t5.g >> data.t5.c >> data.t5.h >> data.t5.k) has5 = true;
        }
    }

    if (!has1 || !has2 || !has3 || !has4 || !has5) {
        throw std::runtime_error("Incomplete data in input file: " + path);
    }
    return data;
}

void validate_input_data(const InputData& d) {
    if (d.t1.a0 <= 0.0 || d.t1.a1 <= 0.0 || d.t1.a2 <= 0.0 || d.t1.x0 <= 0.0
        || d.t1.x0 >= d.t1.a1 / (2.0 * d.t1.a2)) {
        throw std::invalid_argument("Task 1: invalid quadratic function parameters or x0 is not below x_max");
    }
    if (d.t2.A <= 0.0 || d.t2.alpha <= 0.0 || d.t2.beta <= 0.0 || d.t2.K0 <= 0.0 || d.t2.L0 <= 0.0) {
        throw std::invalid_argument("Task 2: A, alpha, beta, K0, L0 must be positive");
    }
    if (d.t2.L0 * (1.0 + d.t2.delta_L_pct / 100.0) <= 0.0) {
        throw std::invalid_argument("Task 2: resulting L after change must be positive");
    }
    if (d.t3.d0 <= 0.0 || d.t3.d1 >= 0.0 || d.t3.s0 < 0.0 || d.t3.s1 <= 0.0
        || d.t3.p0 <= 0.0 || d.t3.p_low < 0.0 || d.t3.p_high <= d.t3.p_low
        || d.t3.d0 + d.t3.d1 * d.t3.p_low <= d.t3.s0 + d.t3.s1 * d.t3.p_low
        || d.t3.d0 + d.t3.d1 * d.t3.p_high >= d.t3.s0 + d.t3.s1 * d.t3.p_high) {
        throw std::invalid_argument("Task 3: invalid linear demand/supply parameters or equilibrium interval");
    }
    if (d.t4.alpha <= 0.0 || d.t4.beta <= 0.0 || d.t4.p1 <= 0.0 || d.t4.p2 <= 0.0 || d.t4.D <= 0.0) {
        throw std::invalid_argument("Task 4: alpha, beta, prices and income D must be positive");
    }
    if (d.t5.a <= 0.0 || d.t5.b <= d.t5.a || d.t5.c <= 0.0 || d.t5.e <= 0.0 || d.t5.g <= 0.0 || d.t5.k <= 0.0 || d.t5.f <= 0.0 || d.t5.h <= 0.0) {
        throw std::invalid_argument("Task 5: invalid Tornqvist parameters (require positive params and a < b)");
    }
    double max_income_grid = 240.0;
    if (d.t5.f >= max_income_grid || d.t5.h >= max_income_grid) {
        throw std::invalid_argument("Task 5: thresholds f and h must be less than max D (240) to observe positive demand");
    }
}

double bisection_root(const std::function<double(double)>& f, double a, double b, double eps) {
    double fa = f(a);
    double fb = f(b);
    if (fa * fb > 0.0) {
        throw std::runtime_error("Bisection: function values at endpoints must have opposite signs");
    }
    while ((b - a) >= eps) {
        double mid = 0.5 * (a + b);
        double fmid = f(mid);
        if (std::abs(fmid) < eps) {
            return mid;
        }
        if (fa * fmid < 0.0) {
            b = mid;
            fb = fmid;
        } else {
            a = mid;
            fa = fmid;
        }
    }
    return 0.5 * (a + b);
}

double central_diff(const std::function<double(double)>& f, double x, double h) {
    return (f(x + h) - f(x - h)) / (2.0 * h);
}

double golden_section_max(const std::function<double(double)>& f, double a, double b, double eps) {
    const double phi = (std::sqrt(5.0) - 1.0) / 2.0;
    double x1 = b - phi * (b - a);
    double x2 = a + phi * (b - a);
    double f1 = f(x1);
    double f2 = f(x2);

    while ((b - a) > eps) {
        if (f1 > f2) {
            b = x2;
            x2 = x1;
            f2 = f1;
            x1 = b - phi * (b - a);
            f1 = f(x1);
        } else {
            a = x1;
            x1 = x2;
            f1 = f2;
            x2 = a + phi * (b - a);
            f2 = f(x2);
        }
    }
    return 0.5 * (a + b);
}

void solve_task1(const Task1Params& p, std::vector<ComparisonRow>& cmp) {
    auto fn = [p](double x) { return p.a0 + p.a1 * x - p.a2 * x * x; };
    auto derivative = [p](double x) { return p.a1 - 2.0 * p.a2 * x; };

    double y0 = fn(p.x0);
    double dy0_analytic = derivative(p.x0);
    double dy0_num = central_diff(fn, p.x0, 1e-5);
    double e_analytic = dy0_analytic * p.x0 / y0;
    double e_num_central = dy0_num * p.x0 / y0;
    double x_max = p.a1 / (2.0 * p.a2);

    std::cout << "\n=== Задание 1: Функция урожайности ===\n";
    std::cout << "  y(x0) = " << y0 << ", y'(x0) = " << dy0_analytic
              << ", E_x(y) = " << e_analytic << "\n";
    std::cout << "  Точка максимума: x_max = " << x_max << "\n";

    std::cout << "  Относительное изменение при росте x на 1%, 5%, 10%:\n";
    for (double pct : {1.0, 5.0, 10.0}) {
        double d = pct / 100.0;
        double exact_pct = (fn(p.x0 * (1.0 + d)) - y0) / y0 * 100.0;
        double approx_pct = e_analytic * pct;
        std::cout << "    +" << pct << "%: точное = " << exact_pct
                  << "%, по эластичности = " << approx_pct << "%\n";
    }

    std::ofstream conv("tables/task1_convergence.csv");
    conv << "delta,e_analytic,e_forward_diff,abs_err\n";
    conv << std::fixed << std::setprecision(8);
    std::cout << "  Сходимость конечно-разностной эластичности:\n";
    for (double delta : {1e-1, 1e-2, 1e-3, 1e-4}) {
        double e_fwd = ((fn(p.x0 * (1.0 + delta)) - y0) / y0) / delta;
        double err = std::abs(e_fwd - e_analytic);
        std::cout << "    delta = " << std::scientific << std::setprecision(0) << delta
                  << std::fixed << std::setprecision(6)
                  << " -> E_числ = " << e_fwd << " (погрешность = " << err << ")\n";
        conv << delta << "," << e_analytic << "," << e_fwd << "," << err << "\n";
    }

    add_comparison(cmp, "Задание 1", "E_x(y)", e_analytic, e_num_central);
}

void solve_task2(const Task2Params& p, std::vector<ComparisonRow>& cmp) {
    auto fn = [p](double K, double L) { return p.A * std::pow(K, p.alpha) * std::pow(L, p.beta); };
    double X0 = fn(p.K0, p.L0);

    double avg_K = X0 / p.K0;
    double avg_L = X0 / p.L0;
    double marg_K_an = p.alpha * avg_K;
    double marg_L_an = p.beta * avg_L;

    double marg_K_num = central_diff([p](double K) { return p.A * std::pow(K, p.alpha) * std::pow(p.L0, p.beta); }, p.K0);
    double marg_L_num = central_diff([p](double L) { return p.A * std::pow(p.K0, p.alpha) * std::pow(L, p.beta); }, p.L0);

    double S_K_an = (p.beta / p.alpha) * (p.K0 / p.L0);
    double S_K_num = marg_L_num / marg_K_num;
    double S_L_an = 1.0 / S_K_an;
    double k_ratio = p.K0 / p.L0;

    double L_new = p.L0 * (1.0 + p.delta_L_pct / 100.0);
    double K_new_exact = std::pow(X0 / (p.A * std::pow(L_new, p.beta)), 1.0 / p.alpha);
    double dK_exact = K_new_exact - p.K0;
    double dK_approx = S_K_an * std::abs(L_new - p.L0);

    std::cout << "\n=== Задание 2: Двухфакторная функция X = A * K^alpha * L^beta ===\n";
    std::cout << "  X0 = " << X0 << ", alpha + beta = " << (p.alpha + p.beta) << " (>1, возрастающая отдача)\n";
    std::cout << "  X/K = " << avg_K << ", dF/dK = " << marg_K_an << " (отношение = " << (avg_K / marg_K_an) << ")\n";
    std::cout << "  X/L = " << avg_L << ", dF/dL = " << marg_L_an << " (отношение = " << (avg_L / marg_L_an) << ")\n";
    std::cout << "  S_K = " << S_K_an << ", S_L = " << S_L_an << ", фондовооруженность k = " << k_ratio << "\n";
    std::cout << "  При dL = " << p.delta_L_pct << "%: dK точн. = " << dK_exact << ", dK прибл. = " << dK_approx << "\n";

    std::ofstream iso("tables/task2_isoquants.csv");
    iso << "L,K_08X0,K_X0,K_12X0\n";
    iso << std::fixed << std::setprecision(6);
    for (int i = 0; i <= 100; ++i) {
        double L = 0.4 * p.L0 + (2.1 * p.L0 - 0.4 * p.L0) * i / 100.0;
        double K08 = std::pow(0.8 * X0 / (p.A * std::pow(L, p.beta)), 1.0 / p.alpha);
        double K10 = std::pow(1.0 * X0 / (p.A * std::pow(L, p.beta)), 1.0 / p.alpha);
        double K12 = std::pow(1.2 * X0 / (p.A * std::pow(L, p.beta)), 1.0 / p.alpha);
        iso << L << "," << K08 << "," << K10 << "," << K12 << "\n";
    }

    std::ofstream cp("tables/task2_control_points.csv");
    cp << "mult,L,K_X0\n";
    cp << std::fixed << std::setprecision(4);
    for (double mult : {0.5, 0.75, 1.0, 1.25, 1.5, 2.0}) {
        double L = mult * p.L0;
        double K = std::pow(X0 / (p.A * std::pow(L, p.beta)), 1.0 / p.alpha);
        cp << mult << "," << L << "," << K << "\n";
    }

    add_comparison(cmp, "Задание 2", "dF/dK", marg_K_an, marg_K_num);
    add_comparison(cmp, "Задание 2", "dF/dL", marg_L_an, marg_L_num);
    add_comparison(cmp, "Задание 2", "S_K (MRTS)", S_K_an, S_K_num);
}

void solve_task3(const Task3Params& p, std::vector<ComparisonRow>& cmp) {
    auto d_fn = [p](double price) { return p.d0 + p.d1 * price; };
    auto s_fn = [p](double price) { return p.s0 + p.s1 * price; };
    auto w_fn = [d_fn](double price) { return price * d_fn(price); };

    double d0 = d_fn(p.p0);
    double s0 = s_fn(p.p0);
    double ed_an = -p.p0 * p.d1 / d0;
    double es_an = p.p0 * p.s1 / s0;
    double w0 = w_fn(p.p0);
    double dw0 = d0 + p.p0 * p.d1;

    double p_inc = p.p0 * 1.05;
    double w_inc_pct = (w_fn(p_inc) - w0) / w0 * 100.0;

    auto excess = [d_fn, s_fn](double price) { return d_fn(price) - s_fn(price); };
    double p_eq_num = bisection_root(excess, p.p_low, p.p_high, 1e-6);
    double p_eq_an = (p.d0 - p.s0) / (p.s1 - p.d1);
    double ed_num_p0 = -central_diff(d_fn, p.p0) * p.p0 / d0;
    double es_num_p0 = central_diff(s_fn, p.p0) * p.p0 / s0;
    double d_eq = d_fn(p_eq_num);
    double ed_eq = -p_eq_num * p.d1 / d_eq;
    double es_eq = p_eq_num * p.s1 / d_eq;

    std::cout << "\n=== Задание 3: Спрос, предложение и выручка ===\n";
    std::cout << "  d(p0) = " << d0 << ", E_p(d) = " << ed_an << "\n";
    std::cout << "  w(p0) = " << w0 << ", w'(p0) = " << dw0 << "\n";
    std::cout << "  При росте цены на 5%: dw/w = " << w_inc_pct << "%\n";
    std::cout << "  s(p0) = " << s0 << ", E_p(s) = " << es_an << "\n";
    std::cout << "  Максимальная выручка: p* = " << -p.d0 / (2.0 * p.d1)
              << ", w_max = " << w_fn(-p.d0 / (2.0 * p.d1)) << "\n";
    std::cout << "  Равновесие: p_равн (аналит.) = " << p_eq_an
              << ", p_равн (бисекция) = " << p_eq_num
              << ", d = s = " << d_eq << "\n";
    std::cout << "  Эластичности в равновесии: спрос = " << ed_eq
              << ", предложение = " << es_eq << "\n";

    std::ofstream mkt("tables/task3_market.csv");
    mkt << "p,d,s,w\n";
    mkt << std::fixed << std::setprecision(6);
    for (int i = 0; i <= 120; ++i) {
        double price = p.p_low + (p.p_high - p.p_low) * i / 120.0;
        mkt << price << "," << d_fn(price) << "," << s_fn(price) << "," << w_fn(price) << "\n";
    }

    add_comparison(cmp, "Задание 3", "p_равн", p_eq_an, p_eq_num);
    add_comparison(cmp, "Задание 3", "E_p(d) при p0", ed_an, ed_num_p0);
    add_comparison(cmp, "Задание 3", "E_p(s) при p0", es_an, es_num_p0);
}

void solve_task4(const Task4Params& p, std::vector<ComparisonRow>& cmp) {
    auto util = [p](double x1, double x2) { return std::pow(x1, p.alpha) * std::pow(x2, p.beta); };

    double x1_an = (p.alpha / (p.alpha + p.beta)) * (p.D / p.p1);
    double x2_an = (p.beta / (p.alpha + p.beta)) * (p.D / p.p2);
    double u_an = util(x1_an, x2_an);
    double du1 = p.alpha * std::pow(x1_an, p.alpha - 1.0) * std::pow(x2_an, p.beta);
    double lambda = du1 / p.p1;

    auto obj = [p, util](double x1) {
        double x2 = (p.D - p.p1 * x1) / p.p2;
        if (x1 <= 0.0 || x2 <= 0.0) return -1.0;
        return util(x1, x2);
    };
    double x1_num = golden_section_max(obj, 1e-6, p.D / p.p1 - 1e-6, 1e-6);
    double x2_num = (p.D - p.p1 * x1_num) / p.p2;
    double u_num = util(x1_num, x2_num);

    double p1_new = p.p1 * (1.0 + p.p1_inc_pct / 100.0);
    double D_new = p.D * (1.0 + p.D_inc_pct / 100.0);
    double x1_new = (p.alpha / (p.alpha + p.beta)) * (D_new / p1_new);
    double x2_new = (p.beta / (p.alpha + p.beta)) * (D_new / p.p2);
    double u_new = util(x1_new, x2_new);

    std::cout << "\n=== Задание 4: Модель поведения потребителя ===\n";
    std::cout << "  Оптимум (аналит.): x1* = " << x1_an << ", x2* = " << x2_an
              << ", u* = " << u_an << ", lambda = " << lambda << "\n";
    std::cout << "  Оптимум (золотое сечение): x1* = " << x1_num << ", x2* = " << x2_num
              << ", u* = " << u_num << "\n";
    std::cout << "  После изменения (+20% p1, +10% D): x1' = " << x1_new
              << " (" << ((x1_new - x1_an) / x1_an * 100.0) << "%), x2' = " << x2_new
              << " (" << ((x2_new - x2_an) / x2_an * 100.0) << "%), u' = " << u_new
              << " (" << ((u_new - u_an) / u_an * 100.0) << "%)\n";

    std::ofstream cons("tables/task4_consumer.csv");
    cons << "x1,budget_x2,indiff_07u,indiff_u,indiff_13u\n";
    cons << std::fixed << std::setprecision(6);
    double x1_max = p.D / p.p1;
    for (int i = 0; i <= 150; ++i) {
        double x1 = x1_max * i / 150.0;
        double xb = std::max(0.0, (p.D - p.p1 * x1) / p.p2);
        double i07 = (x1 >= 40.0) ? std::pow(0.7 * u_an / std::pow(x1, p.alpha), 1.0 / p.beta) : -1000.0;
        double i10 = (x1 >= 40.0) ? std::pow(1.0 * u_an / std::pow(x1, p.alpha), 1.0 / p.beta) : -1000.0;
        double i13 = (x1 >= 40.0) ? std::pow(1.3 * u_an / std::pow(x1, p.alpha), 1.0 / p.beta) : -1000.0;
        cons << x1 << "," << xb << "," << i07 << "," << i10 << "," << i13 << "\n";
    }

    std::ofstream eng("tables/task4_engel.csv");
    eng << "D,x1\n";
    eng << std::fixed << std::setprecision(6);
    for (int i = 0; i <= 40; ++i) {
        double d_val = 1000.0 + 14000.0 * i / 40.0;
        double x1_val = (p.alpha / (p.alpha + p.beta)) * (d_val / p.p1);
        eng << d_val << "," << x1_val << "\n";
    }

    add_comparison(cmp, "Задание 4", "x1*", x1_an, x1_num);
    add_comparison(cmp, "Задание 4", "x2*", x2_an, x2_num);
    add_comparison(cmp, "Задание 4", "u*", u_an, u_num);
}

void solve_task5(const Task5Params& p, std::vector<ComparisonRow>& cmp) {
    auto y1 = [p](double D) { return p.a * D / (D + p.e); };
    auto y2 = [p](double D) { return (D > p.f) ? (p.b * (D - p.f) / (D + p.g)) : 0.0; };
    auto y3 = [p](double D) { return (D > p.h) ? (p.c * D * (D - p.h) / (D + p.k)) : 0.0; };

    auto e1_an = [p](double D) { return p.e / (D + p.e); };
    auto e2_an = [p](double D) { return (p.g + p.f) * D / ((D + p.g) * (D - p.f)); };
    auto e3_an = [p](double D) { return 1.0 + D * (p.h + p.k) / ((D - p.h) * (D + p.k)); };

    std::cout << "\n=== Задание 5: Функции спроса Торнквиста ===\n";
    for (double D : {120.0, 180.0, 240.0}) {
        double v1 = y1(D), v2 = y2(D), v3 = y3(D);
        double E1 = e1_an(D), E2 = e2_an(D), E3 = e3_an(D);
        double E1n = central_diff(y1, D) * D / v1;
        double E2n = central_diff(y2, D) * D / v2;
        double E3n = central_diff(y3, D) * D / v3;

        std::cout << "  D = " << D << ": y=(" << v1 << ", " << v2 << ", " << v3
                  << "), E=(" << E1 << ", " << E2 << ", " << E3 << ")\n";

        if (D == 120.0 || D == 240.0) {
            double tot = v1 + v2 + v3;
            std::cout << "    Доли в сумме (y1+y2+y3=" << tot << "): "
                      << (v1 / tot * 100.0) << "%, "
                      << (v2 / tot * 100.0) << "%, "
                      << (v3 / tot * 100.0) << "%\n";
        }
        if (D == 120.0) {
            add_comparison(cmp, "Задание 5", "E1 (D=120)", E1, E1n);
            add_comparison(cmp, "Задание 5", "E2 (D=120)", E2, E2n);
            add_comparison(cmp, "Задание 5", "E3 (D=120)", E3, E3n);
        }
    }

    std::ofstream tcsv("tables/task5_tornqvist.csv");
    tcsv << "D,y1,y2,y3,E1,E2,E3\n";
    tcsv << std::fixed << std::setprecision(6);
    for (int d = 20; d <= 240; d += 20) {
        double D = static_cast<double>(d);
        double E1 = e1_an(D);
        double E2 = (D > p.f) ? e2_an(D) : 0.0;
        double E3 = (D > p.h) ? e3_an(D) : 0.0;
        tcsv << D << "," << y1(D) << "," << y2(D) << "," << y3(D)
             << "," << E1 << "," << E2 << "," << E3 << "\n";
    }

    std::ofstream tdense("tables/task5_dense.csv");
    tdense << "D,y1,y2,y3,E1,E2,E3\n";
    tdense << std::fixed << std::setprecision(6);
    for (int d = 20; d <= 240; d += 2) {
        double D = static_cast<double>(d);
        double E1 = e1_an(D);
        double E2 = (D > p.f) ? e2_an(D) : 0.0;
        double E3 = (D > p.h + 1.0) ? e3_an(D) : -1.0;
        tdense << D << "," << y1(D) << "," << y2(D) << "," << y3(D)
               << "," << E1 << "," << E2 << "," << E3 << "\n";
    }
}

void save_comparison_table(const std::string& path, const std::vector<ComparisonRow>& rows) {
    std::ofstream out(path);
    out << "task,metric,analytic,numeric,abs_err,rel_err_pct\n";
    out << std::fixed << std::setprecision(8);
    std::cout << "\n=== Сводная таблица погрешностей ===\n";
    for (const auto& r : rows) {
        out << r.task << "," << r.metric << "," << r.analytic << ","
            << r.numeric << "," << r.abs_err << "," << r.rel_err_pct << "\n";
        std::cout << "  " << r.task << " | " << r.metric
                  << " | аналит=" << r.analytic
                  << " | прогр=" << r.numeric
                  << " | отн.погр=" << r.rel_err_pct << "%\n";
    }
}
