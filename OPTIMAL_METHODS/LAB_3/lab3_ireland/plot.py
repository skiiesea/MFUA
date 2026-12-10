import csv
import matplotlib.pyplot as plt

methods = ["genetic", "annealing", "hill_climbing"]

for method in methods:
    route_file = method + "_route.csv"
    x = []
    y = []
    with open(route_file, newline="", encoding="utf-8") as file:
        reader = csv.DictReader(file)
        for row in reader:
            x.append(float(row["longitude"]))
            y.append(float(row["latitude"]))
    plt.figure(figsize=(10, 8))
    plt.plot(x, y, linewidth=0.6)
    plt.scatter(x, y, s=2)
    plt.title(method + " route")
    plt.xlabel("Longitude")
    plt.ylabel("Latitude")
    plt.grid(True)
    plt.tight_layout()
    plt.savefig(method + "_route.png", dpi=200)
    plt.close()

    iterations = []
    distances = []
    with open(method + "_iterations.csv", newline="", encoding="utf-8") as file:
        reader = csv.DictReader(file)
        for row in reader:
            iterations.append(int(row["iteration"]))
            distances.append(float(row["best_distance_km"]))
    plt.figure(figsize=(10, 6))
    plt.plot(iterations, distances)
    plt.title(method + " convergence")
    plt.xlabel("Iteration")
    plt.ylabel("Best route length, km")
    plt.grid(True)
    plt.tight_layout()
    plt.savefig(method + "_convergence.png", dpi=200)
    plt.close()

print("Graphs were saved.")