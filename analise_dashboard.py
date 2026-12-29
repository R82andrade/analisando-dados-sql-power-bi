"""Gera as páginas 1 e 2 do dashboard Financial Sample (projeto DIO).

A página 3 (distribuição geográfica) foi enviada pronta e conferida
contra a mesma base. Uso: python3 analise_dashboard.py
"""
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.ticker as mticker
import pandas as pd

BASE = Path(__file__).resolve().parent
BG = "#eef4f6"
NAVY = "#12344d"
TEAL = "#0f7d86"
TEAL_L = "#3a9aa3"
GOLD = "#d9a84e"
RED = "#c65b54"
BLUE = "#2f5d8a"
PURPLE = "#8b6cc9"
GREY = "#5b7183"
plt.rcParams.update({
    "font.family": "DejaVu Sans",
    "text.color": NAVY,
    "axes.edgecolor": "#c9d6dd",
    "axes.labelcolor": NAVY,
    "xtick.color": GREY,
    "ytick.color": NAVY,
    "figure.facecolor": BG,
    "axes.facecolor": "white",
})

df = pd.read_excel(BASE / "dados" / "Financial Sample.xlsx")
df.columns = [c.strip() for c in df.columns]
df["Date"] = pd.to_datetime(df["Date"])


def mi(v):
    return f"{v/1e6:,.1f}".replace(",", "X").replace(".", ",").replace("X", ".")


def header(fig, kicker, title, subtitle):
    fig.text(0.035, 0.955, kicker, fontsize=17, fontweight="bold", color=TEAL)
    fig.text(0.035, 0.905, title, fontsize=34, fontweight="bold", color=NAVY)
    fig.text(0.035, 0.868, subtitle, fontsize=14.5, color=GREY)


def footer(fig):
    fig.text(0.035, 0.022,
             "Fonte: Financial Sample (amostra do curso, 700 registros, set/2013 a dez/2014). "
             "Valores em US$. Página gerada a partir dos dados para o relatório Power BI.",
             fontsize=10.5, color=GREY)


def style(ax, xlabel=None):
    for s in ["top", "right", "left"]:
        ax.spines[s].set_visible(False)
    ax.grid(axis="x", color="#e3edf1", linewidth=0.9)
    ax.set_axisbelow(True)
    ax.tick_params(length=0, labelsize=12.5)
    if xlabel:
        ax.set_xlabel(xlabel, fontsize=12, color=GREY)


# ---------------- Página 1: visão geral ----------------
total_vendas = df["Sales"].sum()
total_lucro = df["Profit"].sum()
margem = total_lucro / total_vendas
unidades = df["Units Sold"].sum()

fig = plt.figure(figsize=(17.92, 10.08), dpi=100)
header(fig, "ANÁLISE DE VENDAS   /   FINANCIAL SAMPLE",
       "Visão geral de vendas e lucro",
       "Government lidera em vendas e lucro; Enterprise vende muito, mas fecha no prejuízo.")

kpis = [
    ("VENDAS", f"US$ {mi(total_vendas)} mi"),
    ("LUCRO", f"US$ {mi(total_lucro)} mi"),
    ("MARGEM", f"{margem*100:.1f}%".replace(".", ",")),
    ("UNIDADES", f"{unidades/1e6:.3f} mi".replace(".", ",")),
    ("REGISTROS", f"{len(df)}"),
]
for i, (label, value) in enumerate(kpis):
    x = 0.035 + i * 0.19
    card = fig.add_axes([x, 0.745, 0.172, 0.095])
    card.axis("off")
    card.add_patch(plt.Rectangle((0, 0), 1, 1, facecolor="white",
                                 edgecolor="#d7e4ea", linewidth=1.2,
                                 transform=card.transAxes))
    card.text(0.07, 0.68, label, fontsize=12.5, fontweight="bold", color=TEAL,
              transform=card.transAxes)
    card.text(0.07, 0.18, value, fontsize=24, fontweight="bold", color=NAVY,
              transform=card.transAxes)

seg = df.groupby("Segment").agg(vendas=("Sales", "sum"), lucro=("Profit", "sum"))
seg = seg.sort_values("vendas")
prod = df.groupby("Product").agg(vendas=("Sales", "sum"), lucro=("Profit", "sum"))
prod["margem"] = prod["lucro"] / prod["vendas"] * 100
prod = prod.sort_values("vendas")

ax = fig.add_axes([0.105, 0.43, 0.37, 0.25])
bars = ax.barh(seg.index, seg["vendas"] / 1e6, color=TEAL, height=0.62)
ax.bar_label(bars, labels=[f"{mi(v)} mi" for v in seg["vendas"]],
             padding=6, fontsize=12.5, fontweight="bold", color=NAVY)
ax.set_xlim(0, seg["vendas"].max() / 1e6 * 1.22)
ax.set_title("Vendas por segmento", fontsize=17, fontweight="bold",
             color=NAVY, loc="left", pad=12)
style(ax, "US$ milhões")

ax = fig.add_axes([0.60, 0.43, 0.365, 0.25])
seg_l = seg.sort_values("lucro")
colors = [RED if v < 0 else GOLD for v in seg_l["lucro"]]
bars = ax.barh(seg_l.index, seg_l["lucro"] / 1e6, color=colors, height=0.62)
for bar, v in zip(bars, seg_l["lucro"]):
    x = v / 1e6
    ax.text(x + 0.25 if x >= 0 else 0.25, bar.get_y() + bar.get_height() / 2,
            f"{mi(v)} mi", va="center", ha="left",
            fontsize=12.5, fontweight="bold", color=NAVY)
ax.axvline(0, color=NAVY, linewidth=1)
ax.set_xlim(seg_l["lucro"].min() / 1e6 * 3.2, seg_l["lucro"].max() / 1e6 * 1.24)
ax.set_title("Lucro por segmento", fontsize=17, fontweight="bold",
             color=NAVY, loc="left", pad=12)
style(ax, "US$ milhões")

ax = fig.add_axes([0.105, 0.10, 0.37, 0.24])
bars = ax.barh(prod.index, prod["vendas"] / 1e6, color=BLUE, height=0.62)
ax.bar_label(bars, labels=[f"{mi(v)} mi" for v in prod["vendas"]],
             padding=6, fontsize=12.5, fontweight="bold", color=NAVY)
ax.set_xlim(0, prod["vendas"].max() / 1e6 * 1.22)
ax.set_title("Vendas por produto", fontsize=17, fontweight="bold",
             color=NAVY, loc="left", pad=12)
style(ax, "US$ milhões")

ax = fig.add_axes([0.60, 0.10, 0.365, 0.24])
prod_m = prod.sort_values("margem")
bars = ax.barh(prod_m.index, prod_m["margem"], color=PURPLE, height=0.62)
ax.bar_label(bars,
             labels=[f"{v:.1f}%".replace(".", ",") for v in prod_m["margem"]],
             padding=6, fontsize=12.5, fontweight="bold", color=NAVY)
ax.set_xlim(0, prod_m["margem"].max() * 1.25)
ax.set_title("Margem de lucro por produto", fontsize=17, fontweight="bold",
             color=NAVY, loc="left", pad=12)
style(ax, "lucro ÷ vendas (%)")

footer(fig)
fig.savefig(BASE / "imagens" / "01_visao_geral.png", facecolor=BG)
plt.close(fig)

# ---------------- Página 2: análise temporal ----------------
mensal = (df.groupby(df["Date"].dt.to_period("M"))
            .agg(vendas=("Sales", "sum"), lucro=("Profit", "sum")))
mensal.index = mensal.index.to_timestamp()
mensal["margem"] = mensal["lucro"] / mensal["vendas"] * 100
labels = [d.strftime("%b/%y").replace(
    "Jan", "jan").replace("Feb", "fev").replace("Mar", "mar")
    .replace("Apr", "abr").replace("May", "mai").replace("Jun", "jun")
    .replace("Jul", "jul").replace("Aug", "ago").replace("Sep", "set")
    .replace("Oct", "out").replace("Nov", "nov").replace("Dec", "dez")
    for d in mensal.index]

fig = plt.figure(figsize=(17.92, 10.08), dpi=100)
header(fig, "ANÁLISE DE VENDAS   /   FINANCIAL SAMPLE",
       "Evolução mensal: vendas e lucro",
       "Outubro e dezembro de 2014 concentram os picos; a margem oscila entre 10,5% e 17,8%.")

ax = fig.add_axes([0.055, 0.50, 0.91, 0.31])
x = range(len(mensal))
colors = [TEAL_L if d.year == 2013 else TEAL for d in mensal.index]
bars = ax.bar(x, mensal["vendas"] / 1e6, color=colors, width=0.62, zorder=2)
for xi, v in zip(x, mensal["vendas"]):
    if v / 1e6 >= 9:
        ax.text(xi, v / 1e6 + 0.28, mi(v), ha="center", fontsize=12,
                fontweight="bold", color=NAVY)
ax.set_xticks(list(x))
ax.set_xticklabels(labels, fontsize=12)
ax.set_ylim(0, mensal["vendas"].max() / 1e6 * 1.16)
ax.set_title("Vendas por mês (US$ milhões)  —  2013 só tem set a dez na base",
             fontsize=17, fontweight="bold", color=NAVY, loc="left", pad=12)
for s in ["top", "right", "left"]:
    ax.spines[s].set_visible(False)
ax.grid(axis="y", color="#e3edf1", linewidth=0.9)
ax.set_axisbelow(True)
ax.tick_params(length=0, labelsize=12.5)

ax = fig.add_axes([0.055, 0.115, 0.435, 0.27])
ax.plot(x, mensal["lucro"] / 1e6, color=GOLD, linewidth=3.2,
        marker="o", markersize=6, markerfacecolor=NAVY, zorder=3)
ax.fill_between(x, mensal["lucro"] / 1e6, color=GOLD, alpha=0.18)
imax = mensal["lucro"].idxmax()
pos = list(mensal.index).index(imax)
ax.annotate(f"pico: {mi(mensal['lucro'].max())} mi\ndez/14",
            xy=(pos, mensal["lucro"].max() / 1e6),
            xytext=(pos - 3.4, mensal["lucro"].max() / 1e6 * 0.97),
            fontsize=12.5, fontweight="bold", color=NAVY,
            arrowprops=dict(arrowstyle="-", color=GREY))
ax.set_xticks(list(x)[::2])
ax.set_xticklabels(labels[::2], fontsize=11.5, rotation=30, ha="left")
ax.set_title("Lucro por mês (US$ milhões)", fontsize=17, fontweight="bold",
             color=NAVY, loc="left", pad=12)
for s in ["top", "right", "left"]:
    ax.spines[s].set_visible(False)
ax.grid(axis="y", color="#e3edf1", linewidth=0.9)
ax.set_axisbelow(True)
ax.tick_params(length=0, labelsize=12)

ax = fig.add_axes([0.555, 0.115, 0.41, 0.27])
ax.plot(x, mensal["margem"], color=PURPLE, linewidth=3.2,
        marker="o", markersize=6, markerfacecolor=NAVY, zorder=3)
ax.axhline(margem * 100, color=TEAL, linestyle="--", linewidth=1.6)
ax.text(0.1, margem * 100 + 0.35,
        f"média do período: {margem*100:.1f}%".replace(".", ","),
        fontsize=12.5, fontweight="bold", color=TEAL)
ax.set_xticks(list(x)[::2])
ax.set_xticklabels(labels[::2], fontsize=11.5, rotation=30, ha="left")
ax.yaxis.set_major_formatter(mticker.FuncFormatter(
    lambda v, _: f"{v:.0f}%"))
ax.set_title("Margem mensal (lucro ÷ vendas)", fontsize=17,
             fontweight="bold", color=NAVY, loc="left", pad=12)
for s in ["top", "right", "left"]:
    ax.spines[s].set_visible(False)
ax.grid(axis="y", color="#e3edf1", linewidth=0.9)
ax.set_axisbelow(True)
ax.tick_params(length=0, labelsize=12)

footer(fig)
fig.savefig(BASE / "imagens" / "02_analise_temporal.png", facecolor=BG)
plt.close(fig)

print(f"vendas={total_vendas:,.2f} lucro={total_lucro:,.2f} "
      f"margem={margem:.4f} unidades={unidades:,.0f}")
print(seg.sort_values("vendas", ascending=False).round(0).to_string())
print(prod.sort_values("vendas", ascending=False).round(2).to_string())
print(mensal.round(0).to_string())
