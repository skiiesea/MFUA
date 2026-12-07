import csv
import glob
import os
import matplotlib.pyplot as plt
import numpy as np

os.makedirs("graphs", exist_ok=True)

for file_name in glob.glob(os.path.join("results", "set_*_*.csv")):
    with open(file_name, encoding="utf-8") as file:
        rows = list(csv.DictReader(file))
    if not rows:
        continue

    iterations = [int(row["iteration"]) for row in rows]
    values = [float(row["f"]) for row in rows]
    x_values = [float(row["x1"]) for row in rows]
    y_values = [float(row["x2"]) for row in rows]
    name = os.path.splitext(os.path.basename(file_name))[0]

    plt.figure(figsize=(8, 5))
    plt.plot(iterations, values, marker=".", markersize=3)
    plt.xlabel("Номер итерации")
    plt.ylabel("f(x1, x2)")
    plt.title("Сходимость: " + name)
    plt.grid(True)
    plt.tight_layout()
    plt.savefig(os.path.join("graphs", name + "_convergence.png"), dpi=150)
    plt.close()

    x = np.linspace(-1.2, 1.2, 250)
    y = np.linspace(-1.5, 1.5, 250)
    X, Y = np.meshgrid(x, y)
    Z = (4 - 2.1 * X**2 + X**4 / 3) * X**2 + X * Y + (-4 + 4 * Y**2) * Y**2

    plt.figure(figsize=(8, 6))
    plt.contour(X, Y, Z, levels=35)
    plt.plot(x_values, y_values, marker="o", markersize=2, linewidth=1.2)
    plt.scatter([x_values[0]], [y_values[0]], marker="s", label="Начальная точка")
    plt.scatter([x_values[-1]], [y_values[-1]], marker="*", s=100, label="Найденная точка")
    plt.xlabel("x1")
    plt.ylabel("x2")
    plt.title("Траектория: " + name)
    plt.legend()
    plt.grid(True)
    plt.tight_layout()
    plt.savefig(os.path.join("graphs", name + "_trajectory.png"), dpi=150)
    plt.close()

print("Графики сохранены в папке graphs.")
