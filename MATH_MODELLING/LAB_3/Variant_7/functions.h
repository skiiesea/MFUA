#pragma once
#include <iostream>
#include <fstream>
#include <string>
#include <cmath>
#include <iomanip>
#include <stdexcept>
#include "functions_declarations.h"

double getValue(std::string key) {
    std::ifstream file("input.txt");
    std::string name;
    double value=0;
    while(file>>name>>value) {
        if(name==key) return value;
    }
    return 0;
}

double y1(double x,double a0,double a1,double a2) {
    return a0+a1*x-a2*x*x;
}

double production(double k,double l,double a,double alpha,double beta) {
    return a*pow(k,alpha)*pow(l,beta);
}

double demand(double p) {
    return getValue("demand_a")-getValue("demand_b")*p;
}

double supply(double p) {
    return getValue("supply_a")+getValue("supply_b")*p;
}

double utility(double x,double y,double alpha,double beta) {
    return pow(x,alpha)*pow(y,beta);
}

double torn1(double d,double a,double e) {
    return a*d/(d+e);
}

double torn2(double d,double b,double f,double g) {
    return b*(d-f)/(d+g);
}

double torn3(double d,double c,double h,double k) {
    return c*d*(d-h)/(d+k);
}

void saveGraph(std::string name,std::string title,double x[],double y[],int count) {
    double xmin=x[0],xmax=x[0],ymin=y[0],ymax=y[0];
    for(int i=1;i<count;i++) {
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
    for(int i=0;i<count;i++) {
        double px=60+(x[i]-xmin)/(xmax-xmin)*700;
        double py=440-(y[i]-ymin)/(ymax-ymin)*370;
        file<<px<<","<<py<<" ";
    }
    file<<"'/></svg>";
}

void prepare() {
    std::ifstream file("input.txt");
    if(!file) throw std::runtime_error("Cannot open input.txt");
    if(getValue("variant")!=7) throw std::runtime_error("Wrong variant");
    std::ofstream out("results.txt");
    if(!out) throw std::runtime_error("Cannot create results.txt");
}

void foo1() {
    double x0=getValue("x0");
    double a0=getValue("a0");
    double a1=getValue("a1");
    double a2=getValue("a2");
    double y=y1(x0,a0,a1,a2);
    double derivative=a1-2*a2*x0;
    double elasticity=derivative*x0/y;
    double xmax=a1/(2*a2);
    std::cout<<std::fixed<<std::setprecision(6);
    std::cout<<"y(x0) = "<<y<<std::endl;
    std::cout<<"Derivative = "<<derivative<<std::endl;
    std::cout<<"Elasticity = "<<elasticity<<std::endl;
    std::cout<<"Maximum at x = "<<xmax<<std::endl;
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    out<<"TASK 1\n";
    out<<"y(x0) = "<<y<<"\n";
    out<<"Derivative = "<<derivative<<"\n";
    out<<"Elasticity = "<<elasticity<<"\n";
    out<<"Maximum at x = "<<xmax<<"\n";
    std::ofstream csv("task1.csv");
    csv<<"change,exact,prediction\n";
    double changes[3]={0.01,0.05,0.10};
    for(int i=0;i<3;i++) {
        double exact=(y1(x0*(1+changes[i]),a0,a1,a2)-y)/y*100;
        csv<<changes[i]<<","<<exact<<","<<elasticity*changes[i]*100<<"\n";
    }
    double x[101],values[101];
    for(int i=0;i<=100;i++) {
        x[i]=i*0.2;
        values[i]=y1(x[i],a0,a1,a2);
    }
    saveGraph("task1.svg","Function y(x)",x,values,101);
}

void foo2() {
    double a=getValue("A");
    double alpha=getValue("alpha");
    double beta=getValue("beta");
    double k0=getValue("K0");
    double l0=getValue("L0");
    double x0=production(k0,l0,a,alpha,beta);
    double marginalK=alpha*x0/k0;
    double marginalL=beta*x0/l0;
    double newL=l0*(1+getValue("labor_change_percent")/100);
    double newK=k0*pow(l0/newL,beta/alpha);
    std::cout<<"Production = "<<x0<<std::endl;
    std::cout<<"Capital elasticity = "<<alpha<<std::endl;
    std::cout<<"Labor elasticity = "<<beta<<std::endl;
    std::cout<<"Returns to scale = "<<alpha+beta<<std::endl;
    std::cout<<"Marginal capital product = "<<marginalK<<std::endl;
    std::cout<<"Marginal labor product = "<<marginalL<<std::endl;
    std::cout<<"Capital after labor change = "<<newK<<std::endl;
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    out<<"TASK 2\n";
    out<<"Production = "<<x0<<"\n";
    out<<"Capital elasticity = "<<alpha<<"\n";
    out<<"Labor elasticity = "<<beta<<"\n";
    out<<"Returns to scale = "<<alpha+beta<<"\n";
    out<<"Marginal capital product = "<<marginalK<<"\n";
    out<<"Marginal labor product = "<<marginalL<<"\n";
    out<<"Capital after labor change = "<<newK<<"\n\n";
    std::ofstream csv("isoquant.csv");
    csv<<"L,K\n";
    double x[101],values[101];
    for(int i=0;i<=100;i++) {
        double l=10+i;
        double k=pow(x0/(a*pow(l,beta)),1/alpha);
        csv<<l<<","<<k<<"\n";
        x[i]=l;
        values[i]=k;
    }
    saveGraph("task2_isoquant.svg","Production isoquant",x,values,101);
}

void foo3() {
    double p0=getValue("p0");
    double d0=demand(p0);
    double s0=supply(p0);
    double ed=getValue("demand_b")*p0/d0;
    double es=getValue("supply_b")*p0/s0;
    double revenue=p0*d0;
    double newRevenue=p0*1.05*demand(p0*1.05);
    double price=(getValue("demand_a")-getValue("supply_a"))/(getValue("demand_b")+getValue("supply_b"));
    double quantity=demand(price);
    std::cout<<"Demand = "<<d0<<std::endl;
    std::cout<<"Supply = "<<s0<<std::endl;
    std::cout<<"Demand elasticity = "<<ed<<std::endl;
    std::cout<<"Supply elasticity = "<<es<<std::endl;
    std::cout<<"Revenue = "<<revenue<<std::endl;
    std::cout<<"Equilibrium price = "<<price<<std::endl;
    std::cout<<"Equilibrium quantity = "<<quantity<<std::endl;
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    out<<"TASK 3\n";
    out<<"Demand = "<<d0<<"\n";
    out<<"Supply = "<<s0<<"\n";
    out<<"Demand elasticity = "<<ed<<"\n";
    out<<"Supply elasticity = "<<es<<"\n";
    out<<"Revenue = "<<revenue<<"\n";
    out<<"Revenue change after price increase = "<<(newRevenue/revenue-1)*100<<"%\n";
    out<<"Equilibrium price = "<<price<<"\n";
    out<<"Equilibrium quantity = "<<quantity<<"\n\n";
    std::ofstream csv("market.csv");
    csv<<"price,demand,supply,revenue\n";
    double x[121],d[121],s[121],r[121];
    for(int i=0;i<=120;i++) {
        x[i]=i;
        d[i]=demand(i);
        s[i]=supply(i);
        r[i]=i*d[i];
        csv<<x[i]<<","<<d[i]<<","<<s[i]<<","<<r[i]<<"\n";
    }
    saveGraph("task3_demand.svg","Demand",x,d,121);
    saveGraph("task3_supply.svg","Supply",x,s,121);
    saveGraph("task3_revenue.svg","Revenue",x,r,121);
}

void foo4() {
    double alpha=getValue("utility_alpha");
    double beta=getValue("utility_beta");
    double p1=getValue("p1");
    double p2=getValue("p2");
    double income=getValue("income");
    double total=alpha+beta;
    double x1=alpha/total*income/p1;
    double x2=beta/total*income/p2;
    double u=utility(x1,x2,alpha,beta);
    double bestX=0,bestU=0;
    for(double x=0.1;x<income/p1;x+=0.1) {
        double y=(income-p1*x)/p2;
        double current=utility(x,y,alpha,beta);
        if(current>bestU) {
            bestU=current;
            bestX=x;
        }
    }
    double bestY=(income-p1*bestX)/p2;
    std::cout<<"Optimal x1 = "<<x1<<std::endl;
    std::cout<<"Optimal x2 = "<<x2<<std::endl;
    std::cout<<"Maximum utility = "<<u<<std::endl;
    std::cout<<"Numerical x1 = "<<bestX<<std::endl;
    std::cout<<"Numerical x2 = "<<bestY<<std::endl;
    std::cout<<"Numerical utility = "<<bestU<<std::endl;
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    out<<"TASK 4\n";
    out<<"Optimal x1 = "<<x1<<"\n";
    out<<"Optimal x2 = "<<x2<<"\n";
    out<<"Maximum utility = "<<u<<"\n";
    out<<"Numerical x1 = "<<bestX<<"\n";
    out<<"Numerical x2 = "<<bestY<<"\n";
    out<<"Numerical utility = "<<bestU<<"\n";
    out<<"MRS = "<<(alpha/beta)*(x2/x1)<<"\n";
    out<<"Price ratio = "<<p1/p2<<"\n\n";
    std::ofstream csv("consumer.csv");
    csv<<"income,x1,x2\n";
    double x[101],values[101];
    for(int i=0;i<=100;i++) {
        double d=500+i*100;
        x[i]=d;
        values[i]=alpha/total*d/p1;
        csv<<d<<","<<values[i]<<","<<beta/total*d/p2<<"\n";
    }
    saveGraph("task4_engel.svg","Engel curve",x,values,101);
}

void foo5() {
    double e=getValue("torn_e");
    double f=getValue("torn_f");
    double g=getValue("torn_g");
    double h=getValue("torn_h");
    double k=getValue("torn_k");
    std::cout<<"Elasticities at income 120:"<<std::endl;
    std::cout<<"E1 = "<<e/(120+e)<<std::endl;
    std::cout<<"E2 = "<<120*(f+g)/((120-f)*(120+g))<<std::endl;
    std::cout<<"E3 = "<<1+120/(120-h)-120/(120+k)<<std::endl;
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    out<<"TASK 5\n";
    out<<"Engel curves and elasticities\n";
    std::ofstream csv("task5_engel.csv");
    csv<<"income,y1,y2,y3,E1,E2,E3\n";
    double x[12],v1[12],v2[12],v3[12];
    for(int i=0;i<12;i++) {
        double d=100+i*20;
        x[i]=d;
        v1[i]=torn1(d,getValue("torn_a"),e);
        v2[i]=torn2(d,getValue("torn_b"),f,g);
        v3[i]=torn3(d,getValue("torn_c"),h,k);
        double e1=e/(d+e);
        double e2=d*(f+g)/((d-f)*(d+g));
        double e3=1+d/(d-h)-d/(d+k);
        csv<<d<<","<<v1[i]<<","<<v2[i]<<","<<v3[i]<<","<<e1<<","<<e2<<","<<e3<<"\n";
    }
    out<<"Elasticities at income 120:\n";
    out<<"E1 = "<<e/(120+e)<<"\n";
    out<<"E2 = "<<120*(f+g)/((120-f)*(120+g))<<"\n";
    out<<"E3 = "<<1+120/(120-h)-120/(120+k)<<"\n\n";
    saveGraph("task5_good1.svg","Engel curve 1",x,v1,12);
    saveGraph("task5_good2.svg","Engel curve 2",x,v2,12);
    saveGraph("task5_good3.svg","Engel curve 3",x,v3,12);
}
