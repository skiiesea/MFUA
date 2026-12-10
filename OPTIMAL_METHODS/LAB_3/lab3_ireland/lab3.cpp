#include "lab3.h"
#include <algorithm>
#include <chrono>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <numeric>
#include <sstream>

bool load_cities(const std::string& file_name,std::vector<City>& cities){
    std::ifstream file(file_name);
    if(!file.is_open()) return false;
    std::string line;
    bool read_coordinates=false;
    while(std::getline(file,line)){
        if(line=="NODE_COORD_SECTION"){
            read_coordinates=true;
            continue;
        }
        if(!read_coordinates) continue;
        if(line=="EOF") break;
        std::istringstream input(line);
        int id;
        double first,second;
        if(input>>id>>first>>second){
            City city;
            city.id=id;
            city.latitude=first/1000.0;
            city.longitude=second/1000.0;
            cities.push_back(city);
        }
    }
    return !cities.empty();
}

TspSolver::TspSolver(const std::vector<City>& cities):cities_(cities),generator_(std::random_device{}()){}

void TspSolver::build_distances(){
    int count=static_cast<int>(cities_.size());
    distances_.resize(static_cast<size_t>(count)*(count-1)/2);
    const double pi=3.14159265358979323846;
    const double radius=6371.0;
    for(int i=0;i<count;i++){
        double lat1=cities_[i].latitude*pi/180.0;
        for(int j=i+1;j<count;j++){
            double lat2=cities_[j].latitude*pi/180.0;
            double delta_lat=lat2-lat1;
            double delta_lon=(cities_[j].longitude-cities_[i].longitude)*pi/180.0;
            double value=std::sin(delta_lat/2.0)*std::sin(delta_lat/2.0)+std::cos(lat1)*std::cos(lat2)*std::sin(delta_lon/2.0)*std::sin(delta_lon/2.0);
            value=std::min(1.0,std::max(0.0,value));
            double result=2.0*radius*std::asin(std::sqrt(value));
            size_t index=static_cast<size_t>(i)*(2*count-i-1)/2+(j-i-1);
            distances_[index]=static_cast<float>(result);
        }
    }
}

double TspSolver::distance(int first,int second) const{
    if(first==second) return 0.0;
    if(first>second) std::swap(first,second);
    int count=static_cast<int>(cities_.size());
    size_t index=static_cast<size_t>(first)*(2*count-first-1)/2+(second-first-1);
    return distances_[index];
}

double TspSolver::route_distance(const std::vector<int>& route) const{
    double total=0.0;
    int count=static_cast<int>(route.size());
    for(int i=0;i<count;i++) total+=distance(route[i],route[(i+1)%count]);
    return total;
}

double TspSolver::two_opt_change(const std::vector<int>& route,int first,int second) const{
    int count=static_cast<int>(route.size());
    int a=route[(first+count-1)%count];
    int b=route[first];
    int c=route[second];
    int d=route[(second+1)%count];
    return distance(a,c)+distance(b,d)-distance(a,b)-distance(c,d);
}

void TspSolver::apply_two_opt(std::vector<int>& route,int first,int second) const{
    std::reverse(route.begin()+first,route.begin()+second+1);
}

std::vector<int> TspSolver::random_route(){
    std::vector<int> route(cities_.size());
    std::iota(route.begin(),route.end(),0);
    std::shuffle(route.begin(),route.end(),generator_);
    return route;
}

std::vector<int> TspSolver::crossover(const std::vector<int>& first,const std::vector<int>& second){
    int count=static_cast<int>(first.size());
    std::uniform_int_distribution<int> position(0,count-1);
    int left=position(generator_);
    int right=position(generator_);
    if(left>right) std::swap(left,right);
    std::vector<int> child(count,-1);
    std::vector<char> used(count,0);
    for(int i=left;i<=right;i++){
        child[i]=first[i];
        used[first[i]]=1;
    }
    int index=(right+1)%count;
    for(int i=0;i<count;i++){
        int city=second[(right+1+i)%count];
        if(!used[city]){
            child[index]=city;
            used[city]=1;
            index=(index+1)%count;
        }
    }
    return child;
}

int TspSolver::tournament(const std::vector<std::vector<int>>& population,const std::vector<double>& values){
    std::uniform_int_distribution<int> choose(0,static_cast<int>(population.size())-1);
    int best=choose(generator_);
    for(int i=0;i<3;i++){
        int candidate=choose(generator_);
        if(values[candidate]<values[best]) best=candidate;
    }
    return best;
}

Result TspSolver::run_genetic(int population_size,int generations){
    auto start=std::chrono::steady_clock::now();
    std::vector<std::vector<int>> population(population_size);
    std::vector<double> values(population_size);
    for(int i=0;i<population_size;i++){
        population[i]=random_route();
        values[i]=route_distance(population[i]);
    }
    Result result;
    result.name="genetic";
    result.distance=std::numeric_limits<double>::max();
    for(int generation=0;generation<generations;generation++){
        std::vector<int> order(population_size);
        std::iota(order.begin(),order.end(),0);
        std::sort(order.begin(),order.end(),[&](int a,int b){return values[a]<values[b];});
        if(values[order[0]]<result.distance){
            result.distance=values[order[0]];
            result.route=population[order[0]];
        }
        result.history.push_back({generation,result.distance});
        std::vector<std::vector<int>> next_population;
        std::vector<double> next_values;
        next_population.reserve(population_size);
        next_values.reserve(population_size);
        for(int i=0;i<2&&i<population_size;i++){
            next_population.push_back(population[order[i]]);
            next_values.push_back(values[order[i]]);
        }
        std::uniform_real_distribution<double> probability(0.0,1.0);
        while(static_cast<int>(next_population.size())<population_size){
            int first=tournament(population,values);
            int second=tournament(population,values);
            std::vector<int> child=crossover(population[first],population[second]);
            if(probability(generator_)<0.25){
                std::uniform_int_distribution<int> position(0,static_cast<int>(child.size())-1);
                int a=position(generator_);
                int b=position(generator_);
                std::swap(child[a],child[b]);
            }
            double child_value=route_distance(child);
            next_population.push_back(std::move(child));
            next_values.push_back(child_value);
        }
        population=std::move(next_population);
        values=std::move(next_values);
    }
    for(int i=0;i<population_size;i++){
        if(values[i]<result.distance){
            result.distance=values[i];
            result.route=population[i];
        }
    }
    result.history.push_back({generations,result.distance});
    auto finish=std::chrono::steady_clock::now();
    result.iterations=generations;
    result.time_ms=std::chrono::duration_cast<std::chrono::milliseconds>(finish-start).count();
    return result;
}

Result TspSolver::run_annealing(int iterations,double start_temperature,double cooling_rate){
    auto start=std::chrono::steady_clock::now();
    std::vector<int> current=random_route();
    std::vector<int> best=current;
    double current_value=route_distance(current);
    double best_value=current_value;
    double temperature=start_temperature;
    std::uniform_int_distribution<int> position(0,static_cast<int>(current.size())-1);
    std::uniform_real_distribution<double> probability(0.0,1.0);
    Result result;
    result.name="annealing";
    for(int iteration=1;iteration<=iterations;iteration++){
        int first=position(generator_);
        int second=position(generator_);
        if(first>second) std::swap(first,second);
        if(second-first<2|| (first==0&&second==static_cast<int>(current.size())-1)){
            temperature*=cooling_rate;
            continue;
        }
        double change=two_opt_change(current,first,second);
        if(change<0.0||probability(generator_)<std::exp(-change/temperature)){
            apply_two_opt(current,first,second);
            current_value+=change;
            if(current_value<best_value){
                best_value=current_value;
                best=current;
            }
        }
        temperature*=cooling_rate;
        if(iteration%1000==0){
            result.history.push_back({iteration,best_value});
        }
    }
    auto finish=std::chrono::steady_clock::now();
    result.route=std::move(best);
    result.distance=best_value;
    result.iterations=iterations;
    result.time_ms=std::chrono::duration_cast<std::chrono::milliseconds>(finish-start).count();
    result.history.push_back({iterations,best_value});
    return result;
}

Result TspSolver::run_hill_climbing(int iterations){
    auto start=std::chrono::steady_clock::now();
    std::vector<int> current=random_route();
    double current_value=route_distance(current);
    Result result;
    result.name="hill_climbing";
    result.distance=current_value;
    result.route=current;
    std::uniform_int_distribution<int> position(0,static_cast<int>(current.size())-1);
    for(int iteration=1;iteration<=iterations;iteration++){
        int first=position(generator_);
        int second=position(generator_);
        if(first>second) std::swap(first,second);
        if(second-first<2|| (first==0&&second==static_cast<int>(current.size())-1)) continue;
        double change=two_opt_change(current,first,second);
        if(change<0.0){
            apply_two_opt(current,first,second);
            current_value+=change;
            if(current_value<result.distance){
                result.distance=current_value;
                result.route=current;
            }
        }
        if(iteration%1000==0) result.history.push_back({iteration,result.distance});
    }
    auto finish=std::chrono::steady_clock::now();
    result.iterations=iterations;
    result.time_ms=std::chrono::duration_cast<std::chrono::milliseconds>(finish-start).count();
    result.history.push_back({iterations,result.distance});
    return result;
}

void save_result(const Result& result,const std::vector<City>& cities){
    std::ofstream route_file(result.name+"_route.csv");
    route_file<<"id,longitude,latitude\n";
    for(int index:result.route){
        route_file<<cities[index].id<<","<<std::fixed<<std::setprecision(7)<<cities[index].longitude<<","<<cities[index].latitude<<"\n";
    }
    if(!result.route.empty()){
        const City& city=cities[result.route[0]];
        route_file<<city.id<<","<<std::fixed<<std::setprecision(7)<<city.longitude<<","<<city.latitude<<"\n";
    }
    std::ofstream history_file(result.name+"_iterations.csv");
    history_file<<"iteration,best_distance_km\n";
    for(const auto& item:result.history) history_file<<item.first<<","<<std::fixed<<std::setprecision(6)<<item.second<<"\n";
}

void save_summary(const std::vector<Result>& results){
    std::ofstream file("results.csv");
    file<<"method,iterations,time_ms,distance_km\n";
    for(const Result& result:results){
        file<<result.name<<","<<result.iterations<<","<<result.time_ms<<","<<std::fixed<<std::setprecision(6)<<result.distance<<"\n";
    }
}