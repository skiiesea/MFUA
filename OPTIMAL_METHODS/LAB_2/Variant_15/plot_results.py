import csv
import glob
import os

import matplotlib.pyplot as plt
import numpy as np


os.makedirs("graphs", exist_ok=True)

files = glob.glob(os.path.join("results", "set_*_*.csv"))

for file_name in files:
    with open(file_name, encoding="utf-8") as file:
        rows = list(csv.DictReader(file))

    if len(rows) == 0:
        continue

    iterations = []
    values = []
    x_values = []
    y_values = []

    for row in rows:
        iterations.append(int(row["iteration"]))
        values.append(float(row["f"]))
        x_values.append(float(row["x1"]))
        y_values.append(float(row["x2"]))

    name = os.path.splitext(os.path.basename(file_name))[0]

    plt.figure(figsize=(8, 5))
    plt.plot(iterations, values, marker=".", markersize=3)
    plt.xlabel("Номер итерации")
    plt.ylabel("f(x, y)")
    plt.title("Сходимость: " + name)
    plt.grid()
    plt.tight_layout()
    plt.savefig(os.path.join("graphs", name + "_convergence.png"), dpi=150)
    plt.close()

    x = np.linspace(-1.2, 1.2, 250)
    y = np.linspace(-1.5, 1.5, 250)
    X, Y = np.meshgrid(x, y)

    Z = (4 - 2.1 * X**2 + X**4 / 3) * X**2 + X * Y + (-4 + 4 * Y**2) * Y**2

    plt.figure(figsize=(8, 6))
    plt.contour(X, Y, Z, levels=35)
    plt.plot(x_values, y_values, marker="o", markersize=2)
    plt.scatter(x_values[0], y_values[0], marker="s", label="Начальная точка")
    plt.scatter(x_values[-1], y_values[-1], marker="*", s=100, label="Найденная точка")
    plt.xlabel("x")
    plt.ylabel("y")
    plt.title("Траектория: " + name)
    plt.legend()
    plt.grid()
    plt.tight_layout()
    plt.savefig(os.path.join("graphs", name + "_trajectory.png"), dpi=150)
    plt.close()

print("Графики сохранены в папке graphs.")
