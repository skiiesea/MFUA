#include "lab3.h"
#include <algorithm>
#include <chrono>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <limits>
#include <numeric>
#include <sstream>

bool load_cities(const std::string& file_name,std::vector<City>& cities){
    std::ifstream file(file_name);
    if(!file.is_open()) return false;
    std::string line;
    bool read_coordinates=false;
    while(std::getline(file,line)){
        std::istringstream input(line);
        std::string first_word;
        if(!(input>>first_word)) continue;
        if(first_word=="NODE_COORD_SECTION"){read_coordinates=true;continue;}
        if(first_word=="EOF") break;
        if(!read_coordinates) continue;
        int id;
        double first,second;
        try{id=std::stoi(first_word);}catch(...){continue;}
        if(input>>first>>second){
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
    int n=static_cast<int>(cities_.size());
    distances_.resize(static_cast<size_t>(n)*(n-1)/2);
    const double pi=3.14159265358979323846;
    for(int i=0;i<n;i++){
        double lat1=cities_[i].latitude*pi/180.0;
        for(int j=i+1;j<n;j++){
            double lat2=cities_[j].latitude*pi/180.0;
            double dlat=lat2-lat1;
            double dlon=(cities_[j].longitude-cities_[i].longitude)*pi/180.0;
            double value=std::sin(dlat/2)*std::sin(dlat/2)+std::cos(lat1)*std::cos(lat2)*std::sin(dlon/2)*std::sin(dlon/2);
            value=std::min(1.0,std::max(0.0,value));
            size_t index=static_cast<size_t>(i)*(2*n-i-1)/2+(j-i-1);
            distances_[index]=static_cast<float>(12742.0*std::asin(std::sqrt(value)));
        }
    }
}

double TspSolver::distance(int a,int b) const{
    if(a==b) return 0;
    if(a>b) std::swap(a,b);
    int n=static_cast<int>(cities_.size());
    return distances_[static_cast<size_t>(a)*(2*n-a-1)/2+(b-a-1)];
}

double TspSolver::route_distance(const std::vector<int>& route) const{
    double sum=0;
    for(int i=0;i<static_cast<int>(route.size());i++) sum+=distance(route[i],route[(i+1)%route.size()]);
    return sum;
}

double TspSolver::two_opt_change(const std::vector<int>& route,int a,int b) const{
    int n=static_cast<int>(route.size());
    int p=route[(a+n-1)%n],q=route[a],r=route[b],s=route[(b+1)%n];
    return distance(p,r)+distance(q,s)-distance(p,q)-distance(r,s);
}

void TspSolver::apply_two_opt(std::vector<int>& route,int a,int b) const{std::reverse(route.begin()+a,route.begin()+b+1);}

std::vector<int> TspSolver::random_route(){
    std::vector<int> route(cities_.size());
    std::iota(route.begin(),route.end(),0);
    std::shuffle(route.begin(),route.end(),generator_);
    return route;
}

std::vector<int> TspSolver::crossover(const std::vector<int>& a,const std::vector<int>& b){
    int n=static_cast<int>(a.size());
    std::uniform_int_distribution<int> pick(0,n-1);
    int left=pick(generator_),right=pick(generator_);
    if(left>right) std::swap(left,right);
    std::vector<int> child(n,-1);
    std::vector<char> used(n,0);
    for(int i=left;i<=right;i++){child[i]=a[i];used[a[i]]=1;}
    int index=(right+1)%n;
    for(int i=0;i<n;i++){
        int city=b[(right+1+i)%n];
        if(!used[city]){child[index]=city;used[city]=1;index=(index+1)%n;}
    }
    return child;
}

int TspSolver::tournament(const std::vector<std::vector<int>>& population,const std::vector<double>& values){
    std::uniform_int_distribution<int> pick(0,static_cast<int>(population.size())-1);
    int best=pick(generator_);
    for(int i=0;i<3;i++){int candidate=pick(generator_);if(values[candidate]<values[best]) best=candidate;}
    return best;
}

Result TspSolver::run_genetic(int population_size,int generations){
    auto start=std::chrono::steady_clock::now();
    std::vector<std::vector<int>> population(population_size);
    std::vector<double> values(population_size);
    for(int i=0;i<population_size;i++){population[i]=random_route();values[i]=route_distance(population[i]);}
    Result result;result.name="genetic";result.distance=std::numeric_limits<double>::max();
    for(int generation=0;generation<generations;generation++){
        std::vector<int> order(population_size);
        std::iota(order.begin(),order.end(),0);
        std::sort(order.begin(),order.end(),[&](int a,int b){return values[a]<values[b];});
        if(values[order[0]]<result.distance){result.distance=values[order[0]];result.route=population[order[0]];}
        result.history.push_back({generation,result.distance});
        std::vector<std::vector<int>> next;
        std::vector<double> next_values;
        next.reserve(population_size);next_values.reserve(population_size);
        for(int i=0;i<2&&i<population_size;i++){next.push_back(population[order[i]]);next_values.push_back(values[order[i]]);}
        std::uniform_real_distribution<double> chance(0,1);
        while(static_cast<int>(next.size())<population_size){
            auto child=crossover(population[tournament(population,values)],population[tournament(population,values)]);
            if(chance(generator_)<0.25){
                std::uniform_int_distribution<int> pick(0,static_cast<int>(child.size())-1);
                std::swap(child[pick(generator_)],child[pick(generator_)]);
            }
            next_values.push_back(route_distance(child));next.push_back(std::move(child));
        }
        population=std::move(next);values=std::move(next_values);
    }
    for(int i=0;i<population_size;i++) if(values[i]<result.distance){result.distance=values[i];result.route=population[i];}
    result.history.push_back({generations,result.distance});
    result.iterations=generations;
    result.time_ms=std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now()-start).count();
    return result;
}

Result TspSolver::run_annealing(int iterations,double temperature,double cooling){
    auto start=std::chrono::steady_clock::now();
    auto current=random_route(),best=current;
    double current_value=route_distance(current),best_value=current_value;
    std::uniform_int_distribution<int> pick(0,static_cast<int>(current.size())-1);
    std::uniform_real_distribution<double> chance(0,1);
    Result result;result.name="annealing";
    for(int i=1;i<=iterations;i++){
        int a=pick(generator_),b=pick(generator_);
        if(a>b) std::swap(a,b);
        if(b-a>=2&&!(a==0&&b==static_cast<int>(current.size())-1)){
            double change=two_opt_change(current,a,b);
            if(change<0||chance(generator_)<std::exp(-change/temperature)){
                apply_two_opt(current,a,b);current_value+=change;
                if(current_value<best_value){best_value=current_value;best=current;}
            }
        }
        temperature*=cooling;
        if(i%1000==0) result.history.push_back({i,best_value});
    }
    result.route=std::move(best);result.distance=best_value;result.iterations=iterations;
    result.time_ms=std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now()-start).count();
    result.history.push_back({iterations,best_value});
    return result;
}

Result TspSolver::run_hill_climbing(int iterations){
    auto start=std::chrono::steady_clock::now();
    auto current=random_route();
    double current_value=route_distance(current);
    Result result;result.name="hill_climbing";result.distance=current_value;result.route=current;
    std::uniform_int_distribution<int> pick(0,static_cast<int>(current.size())-1);
    for(int i=1;i<=iterations;i++){
        int a=pick(generator_),b=pick(generator_);
        if(a>b) std::swap(a,b);
        if(b-a>=2&&!(a==0&&b==static_cast<int>(current.size())-1)){
            double change=two_opt_change(current,a,b);
            if(change<0){
                apply_two_opt(current,a,b);current_value+=change;
                if(current_value<result.distance){result.distance=current_value;result.route=current;}
            }
        }
        if(i%1000==0) result.history.push_back({i,result.distance});
    }
    result.iterations=iterations;
    result.time_ms=std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now()-start).count();
    result.history.push_back({iterations,result.distance});
    return result;
}

void save_result(const Result& result,const std::vector<City>& cities){
    std::ofstream route(result.name+"_route.csv");
    route<<"id,longitude,latitude\n";
    for(int i:result.route) route<<cities[i].id<<","<<std::fixed<<std::setprecision(7)<<cities[i].longitude<<","<<cities[i].latitude<<"\n";
    if(!result.route.empty()){const City& c=cities[result.route[0]];route<<c.id<<","<<c.longitude<<","<<c.latitude<<"\n";}
    std::ofstream history(result.name+"_iterations.csv");
    history<<"iteration,best_distance_km\n";
    for(auto item:result.history) history<<item.first<<","<<std::fixed<<std::setprecision(6)<<item.second<<"\n";
}

void save_summary(const std::vector<Result>& results){
    std::ofstream file("results.csv");
    file<<"method,iterations,time_ms,distance_km\n";
    for(const Result& r:results) file<<r.name<<","<<r.iterations<<","<<r.time_ms<<","<<std::fixed<<std::setprecision(6)<<r.distance<<"\n";
}