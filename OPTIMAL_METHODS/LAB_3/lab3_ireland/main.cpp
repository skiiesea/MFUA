#include "lab3.h"
#include <iostream>
#include <string>
#include <vector>
int main(int argc,char* argv[]){
    std::string input_file="../Irland.tsp";
    if(argc>1) input_file=argv[1];
    std::vector<City> cities;
    if(!load_cities(input_file,cities)){
        std::cout<<"Cannot read cities from: "<<input_file<<std::endl;
        return 1;
    }
    std::cout<<"Cities: "<<cities.size()<<std::endl;
    TspSolver solver(cities);
    solver.build_distances();
    std::vector<Result> results;
    results.push_back(solver.run_genetic(40,200));
    results.push_back(solver.run_annealing(400000,1000.0,0.99997));
    results.push_back(solver.run_hill_climbing(400000));
    for(const Result& result:results){
        save_result(result,cities);
        std::cout<<result.name<<": "<<result.distance<<" km, "<<result.iterations<<" iterations, "<<result.time_ms<<" ms"<<std::endl;
    }
    save_summary(results);
    return 0;
}