#pragma once
#include "functions_declarations.h"
#include <iostream>
#include <fstream>
#include <vector>
#include <string>
#include <map>
#include <cmath>
#include <iomanip>
#include <algorithm>
#include <stdexcept>
#include <limits>

struct Point { double x; double y; };
struct Series { std::string name; std::vector<Point> points; };

std::map<std::string,double> readInput() {
    std::ifstream file("input.txt");
    std::map<std::string,double> data;
    std::string key;
    double value;
    while (file >> key >> value) data[key] = value;
    return data;
}

double get(const std::map<std::string,double>& data,const std::string& key) {
    if (!data.count(key)) throw std::runtime_error("Missing input: "+key);
    return data.at(key);
}

void saveSvg(const std::string& name,const std::string& title,const std::vector<Series>& series) {
    const int width=900,height=600,left=80,right=30,top=60,bottom=70;
    double xmin=1e100,xmax=-1e100,ymin=1e100,ymax=-1e100;
    for (const auto& s:series) for (const auto& p:s.points) {
        if (std::isfinite(p.x)&&std::isfinite(p.y)) {
            xmin=std::min(xmin,p.x); xmax=std::max(xmax,p.x);
            ymin=std::min(ymin,p.y); ymax=std::max(ymax,p.y);
        }
    }
    if (xmin==xmax) xmax=xmin+1;
    if (ymin==ymax) ymax=ymin+1;
    double dx=(xmax-xmin)*0.05,dy=(ymax-ymin)*0.08;
    xmin-=dx; xmax+=dx; ymin-=dy; ymax+=dy;
    auto sx=[&](double x){return left+(x-xmin)/(xmax-xmin)*(width-left-right);};
    auto sy=[&](double y){return height-bottom-(y-ymin)/(ymax-ymin)*(height-top-bottom);};
    std::ofstream out(name);
    out<<"<svg xmlns='http://www.w3.org/2000/svg' width='900' height='600' viewBox='0 0 900 600'>\n";
    out<<"<rect width='900' height='600' fill='white'/>\n";
    out<<"<text x='450' y='32' text-anchor='middle' font-size='22' font-family='Arial'>"<<title<<"</text>\n";
    out<<"<path d='M "<<left<<" "<<top<<" V "<<height-bottom<<" H "<<width-right<<"' fill='none' stroke='black' stroke-width='2'/>\n";
    for(int i=0;i<=5;i++) {
        double x=xmin+(xmax-xmin)*i/5.0;
        double y=ymin+(ymax-ymin)*i/5.0;
        out<<"<text x='"<<sx(x)<<"' y='"<<height-bottom+24<<"' text-anchor='middle' font-size='12'>"<<std::setprecision(3)<<x<<"</text>\n";
        out<<"<text x='"<<left-10<<"' y='"<<sy(y)+4<<"' text-anchor='end' font-size='12'>"<<std::setprecision(3)<<y<<"</text>\n";
    }
    const char* colors[]={"#2563eb","#dc2626","#16a34a","#9333ea"};
    int ci=0;
    for(const auto& s:series) {
        out<<"<polyline fill='none' stroke='"<<colors[ci%4]<<"' stroke-width='2.5' points='";
        for(const auto& p:s.points) if(std::isfinite(p.x)&&std::isfinite(p.y)) out<<sx(p.x)<<","<<sy(p.y)<<" ";
        out<<"'/>\n";
        if(s.name=="Initial point"&&!s.points.empty()) out<<"<circle cx='"<<sx(s.points[0].x)<<"' cy='"<<sy(s.points[0].y)<<"' r='6' fill='red'/>\n";
        out<<"<text x='"<<left+ci*190<<"' y='"<<height-20<<"' font-size='14' fill='"<<colors[ci%4]<<"'>"<<s.name<<"</text>\n";
        ci++;
    }
    out<<"</svg>\n";
}

double y1(double x,double a0,double a1,double a2){return a0+a1*x-a2*x*x;}
double production(double k,double l,double a,double alpha,double beta){return a*std::pow(k,alpha)*std::pow(l,beta);}
double demand(double p,double a,double b){return a-b*p;}
double supply(double p,double a,double b){return a+b*p;}
double utility(double x,double y,double a,double b){return std::pow(x,a)*std::pow(y,b);}

double bisect(double left,double right,double da,double db,double sa,double sb) {
    for(int i=0;i<100;i++) {
        double middle=(left+right)/2;
        if((demand(left,da,db)-supply(left,sa,sb))*(demand(middle,da,db)-supply(middle,sa,sb))<=0) right=middle;
        else left=middle;
    }
    return (left+right)/2;
}

void task1(std::ofstream& out,const std::map<std::string,double>& data) {
    double a0=get(data,"a0"),a1=get(data,"a1"),a2=get(data,"a2"),x0=get(data,"x0");
    double y=y1(x0,a0,a1,a2),derivative=a1-2*a2*x0;
    double elasticity=derivative*x0/y;
    double maximum=a1/(2*a2);
    out<<"TASK 1\n y(x0) = "<<y<<"\n y'(x0) = "<<derivative<<"\n Elasticity = "<<elasticity<<"\n x_max = "<<maximum<<"\n";
    out<<"Finite changes:\n";
    std::ofstream csv("task1.csv");
    csv<<"delta,exact_percent,elasticity_prediction\n";
    for(double d:{0.01,0.05,0.10}) {
        double exact=(y1(x0*(1+d),a0,a1,a2)-y)/y*100;
        csv<<d<<","<<exact<<","<<elasticity*d*100<<"\n";
        out<<d*100<<"%: "<<exact<<"%, elasticity estimate "<<elasticity*d*100<<"%\n";
    }
    out<<"Convergence table:\n";
    for(double d:{1e-1,1e-2,1e-3,1e-4}) {
        double numeric=(y1(x0*(1+d),a0,a1,a2)-y)/y/d;
        out<<d<<" "<<numeric<<"\n";
    }
    out<<"\n";
}

void task2(std::ofstream& out,const std::map<std::string,double>& data) {
    double a=get(data,"A"),alpha=get(data,"alpha"),beta=get(data,"beta"),k0=get(data,"K0"),l0=get(data,"L0");
    double x0=production(k0,l0,a,alpha,beta);
    double averageK=x0/k0,averageL=x0/l0;
    double marginalK=alpha*x0/k0,marginalL=beta*x0/l0;
    double sk=beta/alpha*k0/l0,sl=1/sk;
    double lNew=l0*(1+get(data,"labor_change_percent")/100);
    double kExact=k0*std::pow(l0/lNew,beta/alpha);
    double kApprox=k0+sk*(l0-lNew);
    double step=1e-4;
    double numericK=(production(k0+step,l0,a,alpha,beta)-production(k0-step,l0,a,alpha,beta))/(2*step);
    double numericL=(production(k0,l0+step,a,alpha,beta)-production(k0,l0-step,a,alpha,beta))/(2*step);
    out<<"TASK 2\n X0 = "<<x0<<"\n Elasticity K = "<<alpha<<"\n Elasticity L = "<<beta<<"\n Returns to scale = "<<alpha+beta<<" (constant)\n";
    out<<"Average capital productivity = "<<averageK<<"\n Average labor productivity = "<<averageL<<"\n Marginal capital productivity = "<<marginalK<<"\n Marginal labor productivity = "<<marginalL<<"\n S_K = "<<sk<<"\n S_L = "<<sl<<"\n Capital-labor ratio = "<<k0/l0<<"\n";
    out<<"Central difference dX/dK = "<<numericK<<", analytic = "<<marginalK<<"\n";
    out<<"Central difference dX/dL = "<<numericL<<", analytic = "<<marginalL<<"\n";
    out<<"For labor decrease by "<<get(data,"labor_change_percent")<<"%: exact K = "<<kExact<<", approximate K = "<<kApprox<<"\n\n";
    std::ofstream csv("isoquant.csv"); csv<<"L,K\n";
    std::vector<Series> graphs;
    for(double level:{0.8*x0,x0,1.2*x0}) {
        Series s; s.name="X="+std::to_string(level);
        for(double l=10;l<=120;l+=2) {
            double k=std::pow(level/(a*std::pow(l,beta)),1/alpha);
            s.points.push_back({l,k});
        }
        graphs.push_back(s);
    }
    for(double factor:{0.5,0.75,1.0,1.25,1.5,2.0}) {
        double l=l0*factor;
        double k=std::pow(x0/(a*std::pow(l,beta)),1/alpha);
        csv<<l<<","<<k<<"\n";
    }
    graphs.push_back({"Initial point",{{l0,k0},{l0,k0}}});
    saveSvg("task2_isoquants.svg","Production function isoquants",graphs);
}

void task3(std::ofstream& out,const std::map<std::string,double>& data) {
    double da=get(data,"demand_a"),db=get(data,"demand_b"),sa=get(data,"supply_a"),sb=get(data,"supply_b");
    double p0=get(data,"p0"),d0=demand(p0,da,db),s0=supply(p0,sa,sb),ed=db*p0/d0,es=sb*p0/s0;
    double revenue=p0*d0,marginal=d0*(1-ed),pNew=p0*1.05;
    double newRevenue=pNew*demand(pNew,da,db),equilibrium=bisect(0,120,da,db,sa,sb);
    double eqDemand=demand(equilibrium,da,db),eqSupply=supply(equilibrium,sa,sb);\n    double eqDemandElasticity=db*equilibrium/eqDemand,eqSupplyElasticity=sb*equilibrium/eqSupply;\n    out<<"TASK 3\\n Demand at p0 = "<<d0<<"\\n Supply at p0 = "<<s0<<"\\n Demand elasticity = "<<ed<<"\\n Supply elasticity = "<<es<<"\\n Revenue = "<<revenue<<"\\n Marginal revenue = "<<marginal<<"\\n Revenue change after price +5% = "<<(newRevenue/revenue-1)*100<<"%\\n Maximum revenue price = "<<da/(2*db)<<"\\n Maximum revenue = "<<(da/(2*db))*(da/2)<<"\\n Equilibrium price = "<<equilibrium<<"\\n Equilibrium quantity = "<<eqDemand<<"\\n Equilibrium demand elasticity = "<<eqDemandElasticity<<"\\n Equilibrium supply elasticity = "<<eqSupplyElasticity<<"\\n\\n";
    Series d{"Demand",{}},s{"Supply",{}},w{"Revenue",{}};
    for(double p=0;p<=120;p+=1) {d.points.push_back({p,demand(p,da,db)});s.points.push_back({p,supply(p,sa,sb)});w.points.push_back({p,p*demand(p,da,db)});}
    saveSvg("task3_market.svg","Demand and supply",{d,s});
    saveSvg("task3_revenue.svg","Revenue function",{w});
}

void task4(std::ofstream& out,const std::map<std::string,double>& data) {
    double alpha=get(data,"utility_alpha"),beta=get(data,"utility_beta"),p1=get(data,"p1"),p2=get(data,"p2"),income=get(data,"income"),total=alpha+beta;
    double x1=alpha/total*income/p1,x2=beta/total*income/p2;
    double u=utility(x1,x2,alpha,beta),lambda=total*u/income;
    double p1new=p1*1.2,incomeNew=income*1.1;
    double nx1=alpha/total*incomeNew/p1new,nx2=beta/total*incomeNew/p2;
    double nu=utility(nx1,nx2,alpha,beta);
    double bestX=0,bestU=-1;
    for(double x=0.1;x<=income/p1;x+=0.1) {
        double y=(income-p1*x)/p2;
        if(y>0&&utility(x,y,alpha,beta)>bestU) {bestU=utility(x,y,alpha,beta);bestX=x;}
    }
    double bestY=(income-p1*bestX)/p2;
    double mrs=(alpha/beta)*(x2/x1);\n    out<<"TASK 4\\n Optimal x1 = "<<x1<<"\\n Optimal x2 = "<<x2<<"\\n Maximum utility = "<<u<<"\\n Lagrange multiplier = "<<lambda<<"\\n MU1/p1 = "<<alpha*u/(x1*p1)<<"\\n MU2/p2 = "<<beta*u/(x2*p2)<<"\\n MRS = "<<mrs<<", price ratio = "<<p1/p2<<"\\n Demand x1(D) = "<<alpha/total<<"*D/p1\\n Demand x2(D) = "<<beta/total<<"*D/p2\\n Income elasticity for both goods = 1\\n Numeric optimum x1 = "<<bestX<<", x2 = "<<bestY<<", utility = "<<bestU<<"\\n New x1 = "<<nx1<<"\\n New x2 = "<<nx2<<"\\n New utility = "<<nu<<"\\n Change x1 = "<<(nx1/x1-1)*100<<"%\\n Change x2 = "<<(nx2/x2-1)*100<<"%\\n Change utility = "<<(nu/u-1)*100<<"%\\n\\n";
    Series budget{"Budget",{}},low{"0.7 U*",{}},middle{"U*",{}},high{"1.3 U*",{}};
    double xmax=income/p1;
    for(double x=1;x<=xmax;x+=2) {
        double budgetY=(income-p1*x)/p2;
        budget.points.push_back({x,budgetY});
        low.points.push_back({x,std::pow(0.7*u/std::pow(x,alpha),1/beta)});
        middle.points.push_back({x,std::pow(u/std::pow(x,alpha),1/beta)});
        high.points.push_back({x,std::pow(1.3*u/std::pow(x,alpha),1/beta)});
    }
    saveSvg("task4_utility.svg","Budget line and indifference curves",{budget,low,middle,high});
    Series engel{"x1(D)",{}};
    for(double d=500;d<=10000;d+=100) engel.points.push_back({d,alpha/total*d/p1});
    saveSvg("task4_engel.svg","Engel curve for good 1",{engel});
}

double t1(double d,double a,double e){return a*d/(d+e);}
double t2(double d,double b,double f,double g){return d>f?b*(d-f)/(d+g):0;}
double t3(double d,double c,double h,double k){return d>h?c*d*(d-h)/(d+k):0;}

void task5(std::ofstream& out,const std::map<std::string,double>& data) {
    double a=get(data,"torn_a"),e=get(data,"torn_e"),b=get(data,"torn_b"),f=get(data,"torn_f"),g=get(data,"torn_g"),c=get(data,"torn_c"),h=get(data,"torn_h"),k=get(data,"torn_k");
    out<<"TASK 5\n y1 = "<<a<<"D/(D+"<<e<<"), y2 = "<<b<<"(D-"<<f<<")/(D+"<<g<<"), y3 = "<<c<<"D(D-"<<h<<")/(D+"<<k<<")\n";
    out<<"Domains: y1 D>=0; y2 D>"<<f<<"; y3 D>"<<h<<"\n Horizontal asymptotes: y1="<<a<<", y2="<<b<<"\n";
    std::ofstream csv("task5_engel.csv"); csv<<"D,y1,y2,y3,E1,E2,E3\n";
    Series s1{"First necessity",{}},s2{"Second necessity",{}},s3{"Luxury",{}},e1s{"E1",{}},e2s{"E2",{}},e3s{"E3",{}};
    for(double d=20;d<=240;d+=20) {
        double v1=t1(d,a,e),v2=t2(d,b,f,g),v3=t3(d,c,h,k);
        double E1=e/(d+e),E2=d*(f+g)/((d-f)*(d+g));
        double E3=d>h?1+d/(d-h)-d/(d+k):std::numeric_limits<double>::quiet_NaN();
        csv<<d<<","<<v1<<","<<v2<<","<<v3<<","<<E1<<","<<E2<<",";
        if(std::isfinite(E3)) csv<<E3; else csv<<"NA";
        csv<<"\n";
        s1.points.push_back({d,v1});s2.points.push_back({d,v2});s3.points.push_back({d,v3});
        e1s.points.push_back({d,E1});e2s.points.push_back({d,E2});if(std::isfinite(E3)) e3s.points.push_back({d,E3});
    }
    out<<"Elasticities:\n";
    for(double d:{120.0,180.0,240.0}) {
        double E1=e/(d+e),E2=d*(f+g)/((d-f)*(d+g)),E3=1+d/(d-h)-d/(d+k);
        out<<"D="<<d<<": E1="<<E1<<", E2="<<E2<<", E3="<<E3<<"\n";
    }
    for(double d:{120.0,240.0}) {
        double v1=t1(d,a,e),v2=t2(d,b,f,g),v3=t3(d,c,h,k),sum=v1+v2+v3;
        out<<"Expense shares at D="<<d<<": y1="<<v1/sum*100<<"%, y2="<<v2/sum*100<<"%, y3="<<v3/sum*100<<"%\n";
    }
    out<<"Numerical elasticities at D=120 (central difference):\n";
    double d=120,step=0.001;
    double n1=((t1(d+step,a,e)-t1(d-step,a,e))/(2*step))*d/t1(d,a,e);
    double n2=((t2(d+step,b,f,g)-t2(d-step,b,f,g))/(2*step))*d/t2(d,b,f,g);
    double n3=((t3(d+step,c,h,k)-t3(d-step,c,h,k))/(2*step))*d/t3(d,c,h,k);
    out<<"E1 numeric = "<<n1<<", E2 numeric = "<<n2<<", E3 numeric = "<<n3<<"\n";
    out<<"Limits: E1 -> 0, E2 -> 0, E3 -> 1 as D -> infinity; E3 -> infinity as D -> "<<h<<"+\n\n";
    saveSvg("task5_engel.svg","Tornqvist Engel curves",{s1,s2,s3});
    saveSvg("task5_elasticity.svg","Income elasticities",{e1s,e2s,e3s});
}


void prepare() {
    std::map<std::string,double> data=readInput();
    if(get(data,"variant")!=7) throw std::runtime_error("This folder is configured for variant 7");
    if(get(data,"x0")<=0||get(data,"p1")<=0||get(data,"p2")<=0||get(data,"income")<=0||get(data,"A")<=0||get(data,"K0")<=0||get(data,"L0")<=0||get(data,"alpha")<=0||get(data,"beta")<=0||get(data,"utility_alpha")<=0||get(data,"utility_beta")<=0||get(data,"demand_b")<=0||get(data,"supply_b")<=0||get(data,"torn_e")<=0||get(data,"torn_g")<=0||get(data,"torn_k")<=0) throw std::runtime_error("Input values must be positive");
    std::ofstream out("results.txt");
}

void foo1() {
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    task1(out,readInput());
}

void foo2() {
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    task2(out,readInput());
}

void foo3() {
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    task3(out,readInput());
}

void foo4() {
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    task4(out,readInput());
}

void foo5() {
    std::ofstream out("results.txt",std::ios::app);
    out<<std::fixed<<std::setprecision(6);
    task5(out,readInput());
}
