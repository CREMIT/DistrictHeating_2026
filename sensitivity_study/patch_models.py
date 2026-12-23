"""Create sensitivity_study/models from the project files (which are only read).

Adds to the COPIES:
  - Pipes.mo: thermal interaction between supply and return (Distance_pipes had no effect).
  - CompleteDistrict.mo: pipe parameters at top level, so one value changes both pipes.
"""
import shutil
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
MODELS = HERE / "models"
MODELS.mkdir(exist_ok=True)
for name in ["SmartGridHX.mo", "Pipes.mo", "PumpModel.mo", "ControlSystem.mo", "Village.mo",
             "CicleGas2_Bloque.mo", "CompleteDistrict.mo", "make_single_file.py"]:
    shutil.copy2(HERE.parent / name, MODELS / name)


def rep(text, old, new, n=1):
    assert text.count(old) == n, (text.count(old), old)
    return text.replace(old, new)


# ------------------------------------------------------------------ Pipes
f = MODELS / "Pipes.mo"
p = f.read_text(encoding="utf-8-sig")
p = rep(p, '  Real Tin(unit = "K") "Inlet temperature read from port_in";', '''  // SENSITIVITY STUDY: thermal interaction with the parallel pipe
  parameter Boolean includeInteraction = false "true = the other pipe of the pair warms the ground around this one";
  parameter Real tauInteraction(unit = "s") = 3600 "Lag on the neighbour temperature (numerical: avoids the algebraic loop supply -> village -> return -> supply)";
  Interfaces.RealInput TNeighbour_in(unit = "K", displayUnit = "degC") if includeInteraction "Water temperature of the parallel pipe" annotation(
    Placement(transformation(origin = {60, 110}, extent = {{-10, -10}, {10, 10}}, rotation = -90), iconTransformation(origin = {60, 100}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
  Real Tin(unit = "K") "Inlet temperature read from port_in";''')
p = rep(p, '  Real R_ground(unit = "m.K/W");', '''  Real R_ground(unit = "m.K/W");
  Real R_self(unit = "m.K/W") "Insulation + ground";
  Real R_mutual(unit = "m.K/W") "Mutual resistance between the two pipes (image method), 0 without interaction";
  Real R_eff(unit = "m.K/W") "Effective resistance including the interaction";
  Real T_eq(unit = "K") "Equivalent ground temperature seen by this pipe";
  Real TNeighbour(unit = "K", start = 333.15, fixed = true) "Lagged temperature of the other pipe";
protected
  Interfaces.RealInput TNeighbour_internal(unit = "K");
public''')
p = rep(p, '  Heat_Loss_per_meter = (Tin - TGround_in)/(R_isolation + R_ground);', '''// Two equal parallel buried pipes, by superposition:
//   T1 - Tg = R_self*q1 + R_mutual*q2 ;  T2 - Tg = R_self*q2 + R_mutual*q1
// Solving for q1:  q1 = (T1 - T_eq)/R_eff. With R_mutual = 0 the original equations are recovered.
  connect(TNeighbour_in, TNeighbour_internal);
  if not includeInteraction then
    TNeighbour_internal = TGround_in;
  end if;
  tauInteraction*der(TNeighbour) = TNeighbour_internal - TNeighbour;
  R_self = R_isolation + R_ground;
  R_mutual = if includeInteraction then 1/(4*Modelica.Constants.pi*Soil_Thermal_Conductivity)*Modelica.Math.log(1 + (2*Burial_Depth/Distance_pipes)^2) else 0;
  R_eff = (R_self^2 - R_mutual^2)/R_self;
  T_eq = TGround_in + R_mutual/R_self*(TNeighbour - TGround_in);
  Heat_Loss_per_meter = (Tin - T_eq)/R_eff;''')
p = rep(p, 'T_Outlet_Pipe = TGround_in + (Tin - TGround_in)*Modelica.Math.exp(-Pipes_lenght/(max(m_flow, 1e-4)*CpWater*(R_isolation + R_ground)));',
        'T_Outlet_Pipe = T_eq + (Tin - T_eq)*Modelica.Math.exp(-Pipes_lenght/(max(m_flow, 1e-4)*CpWater*R_eff));')
f.write_text(p, encoding="utf-8", newline="\n")

# ------------------------------------------------------- CompleteDistrict
f = MODELS / "CompleteDistrict.mo"
c = f.read_text(encoding="utf-8-sig")
c = rep(c, '  // ================================================================ Components', '''  // SENSITIVITY STUDY: pipe parameters at top level, the same for supply and return
  parameter SI.Length pipeDi = 0.2101 "Internal diameter (DN200)";
  parameter SI.Length pipeDo = 0.2191 "External diameter (DN200); change together with pipeDi";
  parameter SI.Length insulationThickness = 0.045;
  parameter SI.ThermalConductivity lambdaInsulation = 0.025;
  parameter SI.ThermalConductivity lambdaSoil = 1.5;
  parameter SI.Length pipeDistance = 1 "Distance between the axes of supply and return";
  parameter Boolean includeInteraction = true "Thermal interaction supply-return" annotation(Evaluate = true);
  // ================================================================ Components''')
c = rep(c, 'Internal_diameter = 0.2101, External_diameter = 0.2191, Burial_Depth = burialDepth, Distance_pipes = 1, Thickness = 0.045, Heat_Conductivity_Isol = 0.025)',
        'Internal_diameter = pipeDi, External_diameter = pipeDo, Burial_Depth = burialDepth, Distance_pipes = pipeDistance, Thickness = insulationThickness, Heat_Conductivity_Isol = lambdaInsulation, Soil_Thermal_Conductivity = lambdaSoil, includeInteraction = includeInteraction)', 2)
c = rep(c, '  // ================================================================ Results', '''  Modelica.Blocks.Interfaces.RealOutput supplyTemperature(unit = "K") "Inlet of the supply pipe";
  Modelica.Blocks.Interfaces.RealOutput returnTemperature(unit = "K") "Inlet of the return pipe";
  // ================================================================ Results''')
c = rep(c, '  // ---------------------------------------------- Energy meters', '''  // ---------------------------------------------- Supply-return interaction
  supplyTemperature = pipes.Tin;
  returnTemperature = pipes1.Tin;
  if includeInteraction then
    connect(returnTemperature, pipes.TNeighbour_in);
    connect(supplyTemperature, pipes1.TNeighbour_in);
  end if;
  // ---------------------------------------------- Energy meters''')
f.write_text(c, encoding="utf-8", newline="\n")
subprocess.run([sys.executable, "make_single_file.py"], cwd=MODELS, check=True)
