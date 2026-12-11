#include "methods.h"
#include <iostream>
#include <fstream>
#include <iomanip>

int main()
{
    Result genetic=genetic_algorithm();
    Result annealing=simulated_annealing();
    Result hill=hill_climbing();

    std::ofstream out("results.csv");
    out<<"Method,Iterations,Time_ms,X1,X2,Function\n";
    out<<std::setprecision(12);
    out<<"Genetic,"<<genetic.iterations<<","<<genetic.time_ms<<","<<genetic.x1<<","<<genetic.x2<<","<<genetic.value<<"\n";
    out<<"Annealing,"<<annealing.iterations<<","<<annealing.time_ms<<","<<annealing.x1<<","<<annealing.x2<<","<<annealing.value<<"\n";
    out<<"HillClimbing,"<<hill.iterations<<","<<hill.time_ms<<","<<hill.x1<<","<<hill.x2<<","<<hill.value<<"\n";
    out.close();

    save_history("genetic.csv",genetic.history);
    save_history("annealing.csv",annealing.history);
    save_history("hill_climbing.csv",hill.history);

    std::cout<<std::fixed<<std::setprecision(8);
    std::cout<<"Genetic: x1="<<genetic.x1<<" x2="<<genetic.x2<<" f="<<genetic.value<<"\n";
    std::cout<<"Annealing: x1="<<annealing.x1<<" x2="<<annealing.x2<<" f="<<annealing.value<<"\n";
    std::cout<<"Hill Climbing: x1="<<hill.x1<<" x2="<<hill.x2<<" f="<<hill.value<<"\n";
    std::cout<<"Results saved to CSV files\n";
    return 0;
}