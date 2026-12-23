"""Tables and figures from results/runs.csv  ->  results/*.png, results/sensitivity.csv"""
from pathlib import Path
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt, numpy as np, pandas as pd
R = Path(__file__).resolve().parent/"results"
BLUE, ORANGE, AQUA, INK, INK2, GRID, AXIS = "#257de0", "#f47230", "#00b894", "#191919", "#666666", "#e7e7e7", "#c2c2c2"
plt.rcParams.update({"font.family": "Segoe UI", "font.size": 9, "text.color": INK, "axes.labelcolor": INK2, "xtick.color": INK2,
    "ytick.color": INK2, "axes.edgecolor": AXIS, "axes.spines.top": False, "axes.spines.right": False, "axes.titlesize": 10,
    "axes.titlelocation": "left", "axes.titleweight": "bold", "axes.titlecolor": INK, "savefig.dpi": 160})
K = 273.15
# key: (label, unit, base value, transform)
P = {"insulation": ("Espesor aislante", "mm", 45, lambda v: v*1e3), "lambda_ins": ("Conductividad aislante", "W/m·K", .025, None),
 "flow_house": ("Caudal por casa", "kg/s", .1, None), "length": ("Longitud tubería", "km", 1, lambda v: v/1e3),
 "houses": ("Número de casas", "", 200, None), "fuel": ("Combustible", "kg/s", .106, None), "tank": ("Volumen tanque", "m³", 200, None),
 "distance": ("Distancia entre tuberías", "m", 1, None), "diameter": ("Diámetro interior", "mm", 210.1, lambda v: v*1e3),
 "depth": ("Profundidad", "m", 1, None), "lambda_soil": ("Conductividad suelo", "W/m·K", 1.5, None),
 "UA_hx": ("UA intercambiador", "W/K", 250, None), "UA_rad": ("UA radiadores", "W/K", 200, None),
 "T_set": ("Consigna interior", "°C", 22, lambda v: v-K), "T_tower": ("Consigna torre", "°C", 55, lambda v: v-K),
 "m_charge": ("Caudal interno de carga", "kg/s", 12.2, None), "T_out": ("T exterior media anual", "°C", 10.7, lambda v: v-K)}
d = pd.read_csv(R/"runs.csv"); b = d[d.param == "base"].iloc[0]
ok = d[(d.rc == 0) | (d.rc == "0")]; ok = ok[ok.days > 7.99].copy()
print("excluded:", sorted(set(d.case)-set(ok.case)))
ok["x"] = [np.nan if p in ("base", "check") else (P[p][3] or (lambda v: v))(v) for p, v in zip(ok.param, ok.value)]
OUT = {"losses_kW": "Pérdidas en tuberías (kW)", "village_kW": "Calor entregado a las casas (kW)", "tower_kW": "Calor tirado en la torre (kW)",
       "efficiency_pct": "Eficiencia global (puntos %)", "T_plant": "T impulsión media (K)", "T_return": "T retorno media (K)",
       "T_in_min": "T interior mínima (K)"}
rows = []
for p, (lab, u, base, _) in P.items():
    s = ok[ok.param == p].sort_values("x")
    if s.empty: continue
    lo, hi = s.iloc[0], s.iloc[-1]
    r = dict(param=lab, unit=u, base=base, low=lo.x, high=hi.x)
    for o in OUT: r[o+"_low"], r[o+"_high"] = lo[o]-b[o], hi[o]-b[o]
    for o in ["losses_kW", "village_kW", "tower_kW", "efficiency_pct"]:   # % change of output per % change of input
        r["elasticity_"+o] = ((hi[o]-lo[o])/b[o])/((hi.x-lo.x)/base) if u != "°C" else np.nan
    rows.append(r)
T = pd.DataFrame(rows); T.to_csv(R/"sensitivity.csv", index=False, float_format="%.4g")

# ---- Fig 1: tornado, one panel per output
show = ["losses_kW", "village_kW", "tower_kW", "efficiency_pct", "T_plant", "T_return"]
fig, axs = plt.subplots(2, 3, figsize=(15, 11.5), layout="constrained")
f = lambda v: f"{v:.3g}".replace(".", ",")
for ax, o in zip(axs.flat, show):
    t = T.assign(m=T[[o+"_low", o+"_high"]].abs().max(axis=1)).sort_values("m")
    y = np.arange(len(t))
    ax.barh(y+.19, t[o+"_low"], .34, color=BLUE, label="Valor bajo"); ax.barh(y-.19, t[o+"_high"], .34, color=ORANGE, label="Valor alto")
    ax.axvline(0, color=AXIS, lw=1); ax.set_yticks(y, [f"{r.param} ({f(r.low)}–{f(r.high)} {r.unit})".replace(" )", ")") for r in t.itertuples()], fontsize=7.5)
    ax.grid(axis="x", color=GRID, lw=.7); ax.set_axisbelow(True); ax.tick_params(length=0); ax.spines["left"].set_visible(False)
    ax.set_title(OUT[o]); ax.set_xlabel(f"Cambio respecto al caso base ({b[o]:.1f}{' °C' if o[0]=='T' else ''})")
h, l = axs[0, 0].get_legend_handles_labels()
fig.legend(h, l, loc="outside upper right", ncols=2, frameon=False)
fig.suptitle("Qué parámetros mueven cada resultado (uno cada vez)", x=.01, ha="left", fontsize=14, fontweight="bold")
fig.savefig(R/"1_tornado.png"); plt.close(fig)

# ---- Fig 2 and 3: response curves of the high-priority parameters
main = ["distance", "insulation", "lambda_ins", "flow_house", "length", "houses", "fuel", "tank"]
def curves(p):
    s = ok[ok.param == p][["x"]+cols]; return pd.concat([s, pd.DataFrame([{"x": P[p][2]} | {c: b[c] for c in cols}])]).sort_values("x")
def grid(title, ylabel, series, fn):
    fig, axs = plt.subplots(2, 4, figsize=(14, 6.8), sharey=True, layout="constrained")
    for ax, p in zip(axs.flat, main):
        s = curves(p)
        for c, (lab, col) in series.items():
            ax.plot(s.x, s[c], color=col, lw=2, marker="o", ms=5, label=lab)
            ax.plot(P[p][2], b[c], "o", ms=10, mfc="white", mec=col, mew=2)
        ax.set_title(P[p][0]); ax.set_xlabel(P[p][1] or "casas"); ax.grid(color=GRID, lw=.7); ax.set_axisbelow(True); ax.tick_params(length=0)
    for a in axs[:, 0]: a.set_ylabel(ylabel)
    if len(series) > 1:
        h, l = axs[0, 0].get_legend_handles_labels(); fig.legend(h, l, loc="outside upper right", ncols=3, frameon=False)
    fig.suptitle(title + "  (círculo hueco = caso base)", x=.01, ha="left", fontsize=13, fontweight="bold"); fig.savefig(R/fn); plt.close(fig)
cols = ["losses_kW", "T_plant", "T_arrival", "T_return"]
grid("Pérdidas de calor en las dos tuberías", "kW", {"losses_kW": ("Pérdidas", BLUE)}, "2_perdidas.png")
grid("Temperaturas de la red", "°C", {"T_plant": ("Salida de planta", BLUE), "T_arrival": ("Llegada al pueblo", ORANGE), "T_return": ("Retorno del pueblo", AQUA)}, "3_temperaturas.png")
pd.set_option("display.width", 250, "display.max_columns", 40, "display.max_rows", 100)
print(ok[["case","losses_kW","loss_pct","village_kW","tower_kW","efficiency_pct","T_plant","T_plant_max","T_plant_min","T_arrival","T_return","T_in_min","T_in_mean","velocity","pump_off_pct","SOC"]].round(2).to_string(index=False))
