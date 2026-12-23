"""One-at-a-time sensitivity sweep of the complete district (8 days, first day discarded as warm-up).
    python run_sweep.py            runs the cases that are still missing
Needs build/district.exe (see README.md). Writes results/runs.csv and results/series/*.csv
"""
import json, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np, pandas as pd

HERE = Path(__file__).resolve().parent
BUILD, RES = HERE/"build", HERE/"results"
(RES/"series").mkdir(parents=True, exist_ok=True)
OM_BIN = r"C:\Program Files\OpenModelica1.27.1-64bit\bin"
WORKERS, DAY = 8, 86400   # ~300 MB each
S = "heatSupplyStorage."
# key: (Modelica parameter, values without the base one)
SWEEP = {
 "insulation":   ("insulationThickness", [0.025, 0.035, 0.07, 0.11]),
 "lambda_ins":   ("lambdaInsulation", [0.020, 0.030, 0.035, 0.040]),
 "flow_house":   ("mPrimaryHouse", [0.06, 0.08, 0.12, 0.14]),
 "length":       ("pipeLength", [500, 1500, 2000, 3000]),
 "houses":       ("nHouses", [100, 150, 250, 300]),
 "fuel":         (S+"m_fuel", [0.0901, 0.09805, 0.11395, 0.1219]),
 "tank":         (S+"V_tank", [50, 100, 300, 500]),
 "distance":     ("pipeDistance", [0.4, 0.6, 2, 3]),
 "diameter":     ("pipeDi", [0.1603, 0.2630]),
 "depth":        ("burialDepth", [0.5, 2.0]),
 "lambda_soil":  ("lambdaSoil", [0.4, 2.5]),
 "UA_hx":        ("village.UAhx", [150, 350]),
 "UA_rad":       ("village.UAradiator", [150, 250]),
 "T_set":        ("village.TSet", [293.15, 297.15]),
 "T_tower":      (S+"T_tower_set", [318.15, 338.15]),
 "m_charge":     (S+"m_charge", [9.0, 15.0]),
 "T_out":        ("weatherProfile.TMean", [280.85, 286.85]),
}
OUTER = {0.1603: 0.1683, 0.2630: 0.2730}
KEEP = ["time","EPlant","EVillage","EPipeLosses","EFuel","EElectricity","ERejected","village.TInMin","village.TInMean",
        "village.TReturn","village.TSupply","village.nHousesHeating","pump.m_flow","pipes.Tin","pipes.T_Outlet_Pipe",
        "pipes1.T_Outlet_Pipe","pipes.v",S+"SOC"]

def cases():
    yield "base", "base", np.nan, ""
    yield "check_no_interaction", "check", 1e6, "pipeDistance=1000000"   # must equal the original model
    for k, (par, vals) in SWEEP.items():
        for v in vals:
            o = f"{par}={v}" + (f",pipeDo={OUTER[v]}" if k == "diameter" else "")
            yield f"{k}_{v}", k, v, o

def metrics(d):
    d = d.drop_duplicates("time", keep="last"); t = d.time.values
    end = t[-1]; dt = end - DAY; w = d[d.time >= DAY]; tw = w.time.values
    E = lambda c: (d[c].iloc[-1] - np.interp(DAY, t, d[c].values))
    mean = lambda c: np.trapezoid(w[c].values, tw)/(tw[-1]-tw[0])
    kW = lambda c: E(c)/dt/1e3
    m = dict(days=end/DAY, plant_kW=kW("EPlant"), village_kW=kW("EVillage"), losses_kW=kW("EPipeLosses"),
             fuel_kW=kW("EFuel"), elec_kW=kW("EElectricity"), tower_kW=kW("ERejected"))
    m["loss_pct"] = 100*m["losses_kW"]/m["plant_kW"]
    m["efficiency_pct"] = 100*(m["elec_kW"]+m["village_kW"])/m["fuel_kW"]
    m |= dict(T_plant=mean("pipes.Tin")-273.15, T_plant_max=w["pipes.Tin"].max()-273.15, T_plant_min=w["pipes.Tin"].min()-273.15,
              T_arrival=mean("pipes.T_Outlet_Pipe")-273.15, T_return=mean("village.TReturn")-273.15,
              T_in_min=w["village.TInMin"].min()-273.15, T_in_mean=mean("village.TInMean")-273.15,
              velocity=mean("pipes.v"), pump_off_pct=100*(w["pump.m_flow"] < 0.01).mean(), SOC=mean(S+"SOC"))
    m["dT_supply"] = m["T_plant"] - m["T_arrival"]
    return m

def run(c):
    name, key, val, ov = c
    js = RES/"series"/f"{name}.json"
    if js.exists(): return
    raw = BUILD/f"{name}.csv"; t0 = time.time()
    cmd = [str(BUILD/"district.exe"), f"-r={raw.name}"] + ([f"-override={ov}"] if ov else [])
    with open(BUILD/f"{name}.log", "w") as log:
        try:
            rc = subprocess.run(cmd, cwd=BUILD, stdin=subprocess.DEVNULL, stdout=log, stderr=log, timeout=1200,
                 env=os.environ | {"OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1", "PATH": OM_BIN+os.pathsep+os.environ["PATH"]}, creationflags=0x4000).returncode
        except subprocess.TimeoutExpired: rc = "timeout"
    row = dict(case=name, param=key, value=val, override=ov, rc=rc)
    try:
        d = pd.read_csv(raw, usecols=KEEP); row |= metrics(d)
        d.iloc[::2].to_csv(RES/"series"/f"{name}.csv", index=False, float_format="%.7g")
        raw.unlink()          # large raw file, written by this script
    except Exception as e: row["error"] = repr(e)
    js.write_text(json.dumps(row)); print(name, rc, f"{time.time()-t0:.0f}s", row.get("error", ""), flush=True)

if __name__ == "__main__":
    with ThreadPoolExecutor(WORKERS) as ex: list(ex.map(run, cases()))
    pd.DataFrame([json.loads((RES/"series"/f"{c[0]}.json").read_text()) for c in cases()]).to_csv(RES/"runs.csv", index=False)
