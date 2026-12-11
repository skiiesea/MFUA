import pandas as pd
import matplotlib.pyplot as plt

for name in ["genetic", "annealing", "hill_climbing"]:
    data = pd.read_csv(name + ".csv")
    plt.plot(data["Iteration"], data["Value"], label=name)

plt.xlabel("Iteration")
plt.ylabel("Function value")
plt.legend()
plt.grid()
plt.savefig("convergence.png", dpi=200)
plt.show()