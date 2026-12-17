#include <iostream>
#include <fstream>
#include <iomanip>
#include <string>
#include <vector>
#include <cmath>
#include <algorithm>
#include <stdexcept>
#include "functions_declarations.h"
#include "functions.h"

double getValue(const std::string& key) {
    std::ifstream file("input.txt");
    std::string name;
    double value;
    while (file >> name) {
        if (name == "variant") {
            file >> name;
        } else {
            file >> value;
            if (name == key) return value;
        }
    }
    throw std::runtime_error("Missing parameter: " + key);
}

void saveGraph(const std::string& name, const std::string& title,
               const std::vector<double>& x, const std::vector<double>& y) {
    double xmin = x[0], xmax = x[0], ymin = y[0], ymax = y[0];
    for (int i = 1; i < static_cast<int>(x.size()); i++) {
        xmin = std::min(xmin, x[i]);
        xmax = std::max(xmax, x[i]);
        ymin = std::min(ymin, y[i]);
        ymax = std::max(ymax, y[i]);
    }
    if (xmax == xmin) xmax = xmin + 1.0;
    if (ymax == ymin) ymax = ymin + 1.0;
    std::ofstream file(name);
    file << "<svg xmlns='http://www.w3.org/2000/svg' width='800' height='500'>";
    file << "<rect width='800' height='500' fill='white'/>";
    file << "<text x='400' y='30' text-anchor='middle' font-size='20'>" << title << "</text>";
    file << "<path d='M 60 50 V 440 H 770' fill='none' stroke='black'/>";
    file << "<polyline fill='none' stroke='blue' stroke-width='2' points='";
    for (int i = 0; i < static_cast<int>(x.size()); i++) {
        double px = 60.0 + (x[i] - xmin) / (xmax - xmin) * 700.0;
        double py = 440.0 - (y[i] - ymin) / (ymax - ymin) * 370.0;
        file << px << "," << py << " ";
    }
    file << "'/></svg>";
}

int main() {
    try {
        std::cout << std::fixed << std::setprecision(6);
        std::ofstream result("result.txt");
        result << std::fixed << std::setprecision(6);

        double x0 = getValue("x0");
        double a0 = getValue("a0");
        double a1 = getValue("a1");
        double a2 = getValue("a2");
        double value = y1(x0, a0, a1, a2);
        double slope = a1 - 2.0 * a2 * x0;
        double elasticity = slope * x0 / value;
        double maximumX = a1 / (2.0 * a2);

        std::cout << "Task 1\ny = " << value << "\nElasticity = " << elasticity
                  << "\nMaximum x = " << maximumX << "\n";
        result << "Task 1\ny = " << value << "\nElasticity = " << elasticity
               << "\nMaximum x = " << maximumX << "\n";

        std::ofstream csv1("task1.csv");
        csv1 << "x,y\n";
        std::vector<double> gx, gy;
        for (int i = 0; i <= 100; i++) {
            double x = i * 0.2;
            gx.push_back(x);
            gy.push_back(y1(x, a0, a1, a2));
            csv1 << x << "," << gy.back() << "\n";
        }
        saveGraph("task1.svg", "Function y(x)", gx, gy);

        double A = getValue("A"), alpha = getValue("alpha"), beta = getValue("beta");
        double K0 = getValue("K0"), L0 = getValue("L0");
        double X0 = production(K0, L0, A, alpha, beta);
        double L1 = L0 * (1.0 + getValue("labor_change_percent") / 100.0);
        double K1 = K0 * std::pow(L0 / L1, beta / alpha);

        std::cout << "\nTask 2\nProduction = " << X0 << "\nNew capital = " << K1 << "\n";
        result << "\nTask 2\nProduction = " << X0 << "\nNew capital = " << K1 << "\n";

        std::ofstream csv2("task2.csv");
        csv2 << "L,K\n";
        gx.clear(); gy.clear();
        for (int i = 0; i <= 100; i++) {
            double l = 10.0 + i;
            double k = std::pow(X0 / (A * std::pow(l, beta)), 1.0 / alpha);
            gx.push_back(l); gy.push_back(k);
            csv2 << l << "," << k << "\n";
        }
        saveGraph("task2.svg", "Production isoquant", gx, gy);

        double da = getValue("demand_a"), db = getValue("demand_b");
        double sa = getValue("supply_a"), sb = getValue("supply_b");
        double p0 = getValue("p0");
        double d0 = demand(p0, da, db), s0 = supply(p0, sa, sb);
        double ed = db * p0 / d0, es = sb * p0 / s0;
        double revenueValue = p0 * d0;
        double pNew = p0 * 1.05;
        double revenueChange = (pNew * demand(pNew, da, db) / revenueValue - 1.0) * 100.0;
        double equilibriumPrice = (da - sa) / (db + sb);
        double equilibriumQuantity = demand(equilibriumPrice, da, db);

        std::cout << "\nTask 3\nDemand = " << d0 << "\nSupply = " << s0
                  << "\nDemand elasticity = " << ed << "\nSupply elasticity = " << es
                  << "\nRevenue = " << revenueValue << "\nRevenue change = " << revenueChange
                  << "%\nEquilibrium price = " << equilibriumPrice
                  << "\nEquilibrium quantity = " << equilibriumQuantity << "\n";
        result << "\nTask 3\nDemand = " << d0 << "\nSupply = " << s0
               << "\nDemand elasticity = " << ed << "\nSupply elasticity = " << es
               << "\nRevenue = " << revenueValue << "\nRevenue change = " << revenueChange
               << "%\nEquilibrium price = " << equilibriumPrice
               << "\nEquilibrium quantity = " << equilibriumQuantity << "\n";

        std::ofstream csv3("task3.csv");
        csv3 << "price,demand,supply,revenue\n";
        gx.clear(); gy.clear();
        std::vector<double> gd, gs, gr;
        for (int i = 0; i <= 120; i++) {
            double p = i;
            double d = demand(p, da, db), s = supply(p, sa, sb);
            gx.push_back(p); gd.push_back(d); gs.push_back(s); gr.push_back(p * d);
            csv3 << p << "," << d << "," << s << "," << p * d << "\n";
        }
        saveGraph("task3_demand.svg", "Demand", gx, gd);
        saveGraph("task3_supply.svg", "Supply", gx, gs);
        saveGraph("task3_revenue.svg", "Revenue", gx, gr);

        alpha = getValue("utility_alpha");
        beta = getValue("utility_beta");
        double p1 = getValue("p1"), p2 = getValue("p2"), income = getValue("income");
        double x1 = alpha / (alpha + beta) * income / p1;
        double x2 = beta / (alpha + beta) * income / p2;
        double u = utility(x1, x2, alpha, beta);
        double bestX = x1;
        double bestU = u;
        for (double x = 0.1; x < income / p1; x += 0.1) {
            double y = (income - p1 * x) / p2;
            double current = utility(x, y, alpha, beta);
            if (current > bestU) { bestU = current; bestX = x; }
        }
        double bestY = (income - p1 * bestX) / p2;

        std::cout << "\nTask 4\nOptimal x1 = " << x1 << "\nOptimal x2 = " << x2
                  << "\nMaximum utility = " << u << "\nNumerical x1 = " << bestX
                  << "\nNumerical x2 = " << bestY << "\nNumerical utility = " << bestU << "\n";
        result << "\nTask 4\nOptimal x1 = " << x1 << "\nOptimal x2 = " << x2
               << "\nMaximum utility = " << u << "\nNumerical x1 = " << bestX
               << "\nNumerical x2 = " << bestY << "\nNumerical utility = " << bestU << "\n";

        std::ofstream csv4("task4.csv");
        csv4 << "income,x1,x2\n";
        gx.clear(); gy.clear();
        for (int i = 0; i <= 100; i++) {
            double d = 500.0 + i * 100.0;
            double xx1 = alpha / (alpha + beta) * d / p1;
            double xx2 = beta / (alpha + beta) * d / p2;
            gx.push_back(d); gy.push_back(xx1);
            csv4 << d << "," << xx1 << "," << xx2 << "\n";
        }
        saveGraph("task4.svg", "Engel curve", gx, gy);

        double ta = getValue("torn_a"), te = getValue("torn_e");
        double tb = getValue("torn_b"), tf = getValue("torn_f"), tg = getValue("torn_g");
        double tc = getValue("torn_c"), th = getValue("torn_h"), tk = getValue("torn_k");
        std::ofstream csv5("task5.csv");
        csv5 << "income,y1,y2,y3,E1,E2,E3\n";
        gx.clear(); gy.clear();
        std::cout << "\nTask 5\n";
        result << "\nTask 5\n";
        for (int i = 0; i <= 11; i++) {
            double d = 20.0 + i * 20.0;
            double v1 = torn1(d, ta, te), v2 = torn2(d, tb, tf, tg), v3 = torn3(d, tc, th, tk);
            double e1 = elasticity_torn1(d, te);
            double e2 = elasticity_torn2(d, tf, tg);
            double e3 = elasticity_torn3(d, th, tk);
            csv5 << d << "," << v1 << "," << v2 << "," << v3 << "," << e1 << "," << e2 << "," << e3 << "\n";
            gx.push_back(d); gy.push_back(v1);
            if (d == 120.0 || d == 240.0) {
                double total = v1 + v2 + v3;
                std::cout << "D = " << d << ": y1 = " << v1 << ", y2 = " << v2 << ", y3 = " << v3
                          << ", E1 = " << e1 << ", E2 = " << e2 << ", E3 = " << e3 << "\n";
                result << "D = " << d << ": y1 = " << v1 << ", y2 = " << v2 << ", y3 = " << v3
                       << ", E1 = " << e1 << ", E2 = " << e2 << ", E3 = " << e3 << "\n";
                std::cout << "Shares = " << v1 / total * 100.0 << "%, " << v2 / total * 100.0
                          << "%, " << v3 / total * 100.0 << "%\n";
                result << "Shares = " << v1 / total * 100.0 << "%, " << v2 / total * 100.0
                       << "%, " << v3 / total * 100.0 << "%\n";
            }
        }
        saveGraph("task5.svg", "Tornqvist demand", gx, gy);
        std::cout << "CSV and graph files saved.\n";
        result << "CSV and graph files saved.\n";
        std::cout << "All results saved to result.txt\n";
        return 0;
    } catch (const std::exception& error) {
        std::cerr << "Error: " << error.what() << "\n";
        return 1;
    }
}