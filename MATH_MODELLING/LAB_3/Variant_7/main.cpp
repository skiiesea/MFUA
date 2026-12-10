#include <iostream>
#include <fstream>
#include <iomanip>
#include <string>
#include <vector>
#include <cmath>
#include "functions.h"
#include "functions_declarations.h"

int main() {
    std::ifstream input("input.txt");
    if(!input) {
        std::cout<<"Cannot open input.txt"<<std::endl;
        return 1;
    }

    auto getValue=[&](std::string key) {
        std::ifstream file("input.txt");
        std::string name;
        double value=0;
        while(file>>name) {
            if(name=="variant") {
                file>>name;
            } else {
                file>>value;
                if(name==key) return value;
            }
        }
        return value;
    };

    auto saveGraph=[](std::string name,std::string title,std::vector<double> x,std::vector<double> y) {
        double xmin=x[0],xmax=x[0],ymin=y[0],ymax=y[0];
        for(int i=1;i<x.size();i++) {
            if(x[i]<xmin) xmin=x[i];
            if(x[i]>xmax) xmax=x[i];
            if(y[i]<ymin) ymin=y[i];
            if(y[i]>ymax) ymax=y[i];
        }
        if(xmax==xmin) xmax=xmin+1;
        if(ymax==ymin) ymax=ymin+1;
        std::ofstream file(name);
        file<<"<svg xmlns='http://www.w3.org/2000/svg' width='800' height='500'>";
        file<<"<rect width='800' height='500' fill='white'/>";
        file<<"<text x='400' y='30' text-anchor='middle' font-size='20'>"<<title<<"</text>";
        file<<"<path d='M 60 50 V 440 H 770' fill='none' stroke='black'/>";
        file<<"<polyline fill='none' stroke='blue' stroke-width='2' points='";
        for(int i=0;i<x.size();i++) {
            double px=60+(x[i]-xmin)/(xmax-xmin)*700;
            double py=440-(y[i]-ymin)/(ymax-ymin)*370;
            file<<px<<","<<py<<" ";
        }
        file<<"'/></svg>";
    };

    std::ofstream result("results.txt");
    std::ofstream csv;
    std::cout<<std::fixed<<std::setprecision(6);
    result<<std::fixed<<std::setprecision(6);

    double x0=getValue("x0"),a0=getValue("a0"),a1=getValue("a1"),a2=getValue("a2");
    double y=y1(x0,a0,a1,a2),derivative=a1-2*a2*x0,elasticity=derivative*x0/y;
    double xmax=a1/(2*a2);
    std::cout<<"Task 1"<<std::endl;
    std::cout<<"y = "<<y<<" Elasticity = "<<elasticity<<" Maximum x = "<<xmax<<std::endl;
    result<<"Task 1\ny = "<<y<<"\nElasticity = "<<elasticity<<"\nMaximum x = "<<xmax<<"\n";
    csv.open("task1.csv");
    csv<<"change,exact,prediction\n";
    double changes[4]={0.1,0.01,0.001,0.0001};
    for(int i=0;i<4;i++) {
        double exact=(y1(x0*(1+changes[i]),a0,a1,a2)-y)/y*100;
        csv<<changes[i]<<","<<exact<<","<<elasticity*changes[i]*100<<"\n";
    }
    std::vector<double> gx,gy;
    for(int i=0;i<=100;i++) {
        gx.push_back(i*0.2);
        gy.push_back(y1(gx[i],a0,a1,a2));
    }
    saveGraph("task1.svg","Function y(x)",gx,gy);

    double A=getValue("A"),alpha=getValue("alpha"),beta=getValue("beta");
    double K=getValue("K0"),L=getValue("L0");
    double X=production(K,L,A,alpha,beta);
    double newL=L*(1+getValue("labor_change_percent")/100);
    double newK=K*pow(L/newL,beta/alpha);
    std::cout<<"Task 2"<<std::endl;
    std::cout<<"Production = "<<X<<" New capital = "<<newK<<std::endl;
    result<<"\nTask 2\nProduction = "<<X<<"\nNew capital = "<<newK<<"\n";
    csv.open("isoquant.csv");
    csv<<"L,K\n";
    gx.clear();gy.clear();
    for(int i=0;i<=100;i++) {
        double l=10+i;
        double k=pow(X/(A*pow(l,beta)),1/alpha);
        gx.push_back(l);gy.push_back(k);
        csv<<l<<","<<k<<"\n";
    }
    saveGraph("task2.svg","Production isoquant",gx,gy);

    double da=getValue("demand_a"),db=getValue("demand_b");
    double sa=getValue("supply_a"),sb=getValue("supply_b");
    double p0=getValue("p0"),d0=demand(p0,da,db),s0=supply(p0,sa,sb);
    double price=(da-sa)/(db+sb),quantity=demand(price,da,db);
    double revenue=p0*d0,newRevenue=p0*1.05*demand(p0*1.05,da,db);
    std::cout<<"Task 3"<<std::endl;
    std::cout<<"Demand = "<<d0<<" Supply = "<<s0<<" Equilibrium price = "<<price<<std::endl;
    result<<"\nTask 3\nDemand = "<<d0<<"\nSupply = "<<s0<<"\nDemand elasticity = "<<db*p0/d0<<"\nSupply elasticity = "<<sb*p0/s0<<"\nRevenue = "<<revenue<<"\nRevenue change = "<<(newRevenue/revenue-1)*100<<"%\nEquilibrium price = "<<price<<"\nEquilibrium quantity = "<<quantity<<"\n";
    csv.open("market.csv");
    csv<<"price,demand,supply,revenue\n";
    gx.clear();gy.clear();
    std::vector<double> gd,gs,gr;
    for(int i=0;i<=120;i++) {
        double p=i,d=demand(p,da,db),s=supply(p,sa,sb);
        gx.push_back(p);gd.push_back(d);gs.push_back(s);gr.push_back(p*d);
        csv<<p<<","<<d<<","<<s<<","<<p*d<<"\n";
    }
    saveGraph("task3_demand.svg","Demand",gx,gd);
    saveGraph("task3_supply.svg","Supply",gx,gs);
    saveGraph("task3_revenue.svg","Revenue",gx,gr);

    alpha=getValue("utility_alpha");beta=getValue("utility_beta");
    double p1=getValue("p1"),p2=getValue("p2"),income=getValue("income");
    double total=alpha+beta;
    double x1=alpha/total*income/p1,x2=beta/total*income/p2;
    double u=utility(x1,x2,alpha,beta),bestX=0,bestU=0;
    for(double x=0.1;x<income/p1;x+=0.1) {
        double yy=(income-p1*x)/p2,current=utility(x,yy,alpha,beta);
        if(current>bestU) {bestU=current;bestX=x;}
    }
    double bestY=(income-p1*bestX)/p2;
    std::cout<<"Task 4"<<std::endl;
    std::cout<<"Optimal x1 = "<<x1<<" x2 = "<<x2<<" Utility = "<<u<<std::endl;
    result<<"\nTask 4\nOptimal x1 = "<<x1<<"\nOptimal x2 = "<<x2<<"\nMaximum utility = "<<u<<"\nNumerical x1 = "<<bestX<<"\nNumerical x2 = "<<bestY<<"\nNumerical utility = "<<bestU<<"\n";
    csv.open("consumer.csv");
    csv<<"income,x1,x2\n";
    gx.clear();gy.clear();
    for(int i=0;i<=100;i++) {
        double d=500+i*100,v1=alpha/total*d/p1,v2=beta/total*d/p2;
        gx.push_back(d);gy.push_back(v1);
        csv<<d<<","<<v1<<","<<v2<<"\n";
    }
    saveGraph("task4.svg","Engel curve",gx,gy);

    double e=getValue("torn_e"),f=getValue("torn_f"),g=getValue("torn_g");
    double h=getValue("torn_h"),k=getValue("torn_k");
    double ta=getValue("torn_a"),tb=getValue("torn_b"),tc=getValue("torn_c");
    csv.open("task5.csv");
    csv<<"income,y1,y2,y3,E1,E2,E3\n";
    gx.clear();gy.clear();
    for(int i=0;i<12;i++) {
        double d=100+i*20,v1=torn1(d,ta,e),v2=torn2(d,tb,f,g),v3=torn3(d,tc,h,k);
        double e1=e/(d+e),e2=d*(f+g)/((d-f)*(d+g)),e3=1+d/(d-h)-d/(d+k);
        csv<<d<<","<<v1<<","<<v2<<","<<v3<<","<<e1<<","<<e2<<","<<e3<<"\n";
        gx.push_back(d);gy.push_back(v1);
    }
    saveGraph("task5.svg","Engel curve 1",gx,gy);
    std::cout<<"All results and CSV files saved."<<std::endl;
    return 0;
}
