#include "methods.h"
#include <cmath>
#include <random>
#include <algorithm>
#include <fstream>
#include <chrono>

double function15(double x1,double x2)
{
    return (4-2.1*x1*x1+std::pow(x1,4)/3)*x1*x1+x1*x2+(-4+4*x2*x2)*x2*x2;
}

void save_history(const std::string& filename,const std::vector<double>& history)
{
    std::ofstream out(filename);
    out<<"Iteration,Value\n";
    for(size_t i=0;i<history.size();i++)
        out<<i<<","<<history[i]<<"\n";
}

Result genetic_algorithm()
{
    const int population_size=60;
    const int generations=500;
    std::mt19937 generator(15);
    std::uniform_real_distribution<double> x_dist(-3,3);
    std::uniform_real_distribution<double> y_dist(-2,2);
    std::uniform_real_distribution<double> chance(0,1);
    std::vector<std::pair<double,double>> population(population_size);
    for(auto& p:population)
        p={x_dist(generator),y_dist(generator)};
    auto start=std::chrono::high_resolution_clock::now();
    Result result{};
    result.value=1e100;
    for(int generation=0;generation<generations;generation++)
    {
        std::sort(population.begin(),population.end(),[](auto a,auto b){return function15(a.first,a.second)<function15(b.first,b.second);});
        if(function15(population[0].first,population[0].second)<result.value)
        {
            result.x1=population[0].first;
            result.x2=population[0].second;
            result.value=function15(result.x1,result.x2);
        }
        result.history.push_back(result.value);
        std::vector<std::pair<double,double>> next;
        next.push_back(population[0]);
        next.push_back(population[1]);
        while((int)next.size()<population_size)
        {
            int a=generator()%20;
            int b=generator()%20;
            double x=(population[a].first+population[b].first)/2;
            double y=(population[a].second+population[b].second)/2;
            if(chance(generator)<0.3)
            {
                x+=std::normal_distribution<double>(0,0.3)(generator);
                y+=std::normal_distribution<double>(0,0.3)(generator);
            }
            x=std::max(-3.0,std::min(3.0,x));
            y=std::max(-2.0,std::min(2.0,y));
            next.push_back({x,y});
        }
        population=next;
    }
    result.iterations=generations;
    auto finish=std::chrono::high_resolution_clock::now();
    result.time_ms=std::chrono::duration<double,std::milli>(finish-start).count();
    return result;
}

Result simulated_annealing()
{
    std::mt19937 generator(16);
    std::uniform_real_distribution<double> x_dist(-3,3);
    std::uniform_real_distribution<double> y_dist(-2,2);
    std::uniform_real_distribution<double> chance(0,1);
    Result result{};
    double x=x_dist(generator);
    double y=y_dist(generator);
    double value=function15(x,y);
    double best_x=x,best_y=y,best_value=value;
    double temperature=1.0;
    const int iterations=300000;
    auto start=std::chrono::high_resolution_clock::now();
    for(int i=0;i<iterations;i++)
    {
        double nx=x+std::normal_distribution<double>(0,0.15)(generator);
        double ny=y+std::normal_distribution<double>(0,0.15)(generator);
        nx=std::max(-3.0,std::min(3.0,nx));
        ny=std::max(-2.0,std::min(2.0,ny));
        double next_value=function15(nx,ny);
        if(next_value<value || chance(generator)<std::exp((value-next_value)/temperature))
        {
            x=nx;
            y=ny;
            value=next_value;
        }
        if(value<best_value)
        {
            best_x=x;
            best_y=y;
            best_value=value;
        }
        if(i%100==0)
            result.history.push_back(best_value);
        temperature*=0.99997;
    }
    result.x1=best_x;
    result.x2=best_y;
    result.value=best_value;
    result.iterations=iterations;
    auto finish=std::chrono::high_resolution_clock::now();
    result.time_ms=std::chrono::duration<double,std::milli>(finish-start).count();
    return result;
}

Result hill_climbing()
{
    std::mt19937 generator(17);
    std::uniform_real_distribution<double> x_dist(-3,3);
    std::uniform_real_distribution<double> y_dist(-2,2);
    Result result{};
    double x=x_dist(generator);
    double y=y_dist(generator);
    double value=function15(x,y);
    const int iterations=300000;
    double step=0.2;
    auto start=std::chrono::high_resolution_clock::now();
    for(int i=0;i<iterations;i++)
    {
        double nx=x+std::uniform_real_distribution<double>(-step,step)(generator);
        double ny=y+std::uniform_real_distribution<double>(-step,step)(generator);
        nx=std::max(-3.0,std::min(3.0,nx));
        ny=std::max(-2.0,std::min(2.0,ny));
        double next_value=function15(nx,ny);
        if(next_value<value)
        {
            x=nx;
            y=ny;
            value=next_value;
        }
        if(i%100==0)
            result.history.push_back(value);
        if(i>0 && i%50000==0)
            step*=0.7;
    }
    result.x1=x;
    result.x2=y;
    result.value=value;
    result.iterations=iterations;
    auto finish=std::chrono::high_resolution_clock::now();
    result.time_ms=std::chrono::duration<double,std::milli>(finish-start).count();
    return result;
}