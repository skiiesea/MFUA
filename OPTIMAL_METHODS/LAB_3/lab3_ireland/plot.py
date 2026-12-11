import csv
import matplotlib.pyplot as plt

for method in ["genetic", "annealing", "hill_climbing"]:
    x = []
    y = []
    with open(method + "_route.csv", newline="", encoding="utf-8") as file:
        for row in csv.DictReader(file):
            x.append(float(row["longitude"]))
            y.append(float(row["latitude"]))
    plt.figure(figsize=(10, 8))
    plt.plot(x, y, linewidth=0.6)
    plt.scatter(x, y, s=2)
    plt.xlabel("Longitude")
    plt.ylabel("Latitude")
    plt.title(method + " route")
    plt.grid(True)
    plt.tight_layout()
    plt.savefig(method + "_route.png", dpi=200)
    plt.close()
    steps = []
    values = []
    with open(method + "_iterations.csv", newline="", encoding="utf-8") as file:
        for row in csv.DictReader(file):
            steps.append(int(row["iteration"]))
            values.append(float(row["best_distance_km"]))
    plt.figure(figsize=(10, 6))
    plt.plot(steps, values)
    plt.xlabel("Iteration")
    plt.ylabel("Best route length, km")
    plt.title(method + " convergence")
    plt.grid(True)
    plt.tight_layout()
    plt.savefig(method + "_convergence.png", dpi=200)
    plt.close()
print("Graphs were saved.")