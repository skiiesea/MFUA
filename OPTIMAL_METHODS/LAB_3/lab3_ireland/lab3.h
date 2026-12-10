#pragma once
#include <string>
#include <vector>
#include <random>
#include <utility>

struct City{
    int id;
    double latitude;
    double longitude;
};

struct Result{
    std::string name;
    std::vector<int> route;
    std::vector<std::pair<int,double>> history;
    double distance;
    int iterations;
    long long time_ms;
};

bool load_cities(const std::string& file_name,std::vector<City>& cities);
void save_result(const Result& result,const std::vector<City>& cities);
void save_summary(const std::vector<Result>& results);

class TspSolver{
public:
    explicit TspSolver(const std::vector<City>& cities);
    void build_distances();
    Result run_genetic(int population_size,int generations);
    Result run_annealing(int iterations,double start_temperature,double cooling_rate);
    Result run_hill_climbing(int iterations);
private:
    std::vector<City> cities_;
    std::vector<float> distances_;
    std::mt19937 generator_;
    double distance(int first,int second) const;
    double route_distance(const std::vector<int>& route) const;
    double two_opt_change(const std::vector<int>& route,int first,int second) const;
    void apply_two_opt(std::vector<int>& route,int first,int second) const;
    std::vector<int> random_route();
    std::vector<int> crossover(const std::vector<int>& first,const std::vector<int>& second);
    int tournament(const std::vector<std::vector<int>>& population,const std::vector<double>& values);
};