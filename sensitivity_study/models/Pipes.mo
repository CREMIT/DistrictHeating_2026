model Pipes
  
  import Modelica.Blocks.Interfaces;
  import Modelica.Thermal.HeatTransfer.Interfaces.{HeatPort_a,HeatPort_b};
  Interfaces.RealInput m_flow(unit = "kg/s") "Mass flow rate from PumpModel" annotation(
    Placement(transformation(origin = {0, 110}, extent = {{-10, -10}, {10, 10}}, rotation = -90), iconTransformation(origin = {0, 100}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
  Interfaces.RealInput TGround_in(unit = "K", displayUnit = "degC") "Undisturbed ground temperature from weather profile" annotation(
    Placement(transformation(origin = {0, -110}, extent = {{-10, -10}, {10, 10}}, rotation = 90), iconTransformation(origin = {0, -100}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
  
  // SENSITIVITY STUDY: thermal interaction with the parallel pipe
  parameter Boolean includeInteraction = false "true = the other pipe of the pair warms the ground around this one";
  parameter Real tauInteraction(unit = "s") = 3600 "Lag on the neighbour temperature (numerical: avoids the algebraic loop supply -> village -> return -> supply)";
  Interfaces.RealInput TNeighbour_in(unit = "K", displayUnit = "degC") if includeInteraction "Water temperature of the parallel pipe" annotation(
    Placement(transformation(origin = {60, 110}, extent = {{-10, -10}, {10, 10}}, rotation = -90), iconTransformation(origin = {60, 100}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
  Real Tin(unit = "K") "Inlet temperature read from port_in";
  
  //HeatPorts
  HeatPort_a port_in "Inlet heat port" annotation(
    Placement(transformation(origin = {-100, 0}, extent = {{-10, -10}, {10, 10}}), iconTransformation(origin = {-100, 0}, extent = {{-10, -10}, {10, 10}})));
  HeatPort_b port_out "Outlet heat port" annotation(
    Placement(transformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}}), iconTransformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}})));
  
  //Parameters
  final constant Real pi = 2*Modelica.Math.asin(1.0);  
 
  //Pipe geometry
  parameter Real Pipes_lenght(unit = "m") "Pipe length";
  parameter Real Internal_diameter(unit = "m") = 0.1071 "Pipe internal diameter" annotation(
    choices(
      choice = 0.0291 "0.0291 m (DN25)",
      choice = 0.0372 "0.0372 m (DN32)",
      choice = 0.0431 "0.0431 m (DN40)",
      choice = 0.0545 "0.0545 m (DN50)",
      choice = 0.0703 "0.0703 m (DN65)",
      choice = 0.0825 "0.0825 m (DN80)",
      choice = 0.1071 "0.1071 m (DN100)",
      choice = 0.1325 "0.1325 m (DN125)",
      choice = 0.1603 "0.1603 m (DN150)",
      choice = 0.2101 "0.2101 m (DN200)",
      choice = 0.2630 "0.2630 m (DN250)",
      choice = 0.3127 "0.3127 m (DN300)"
    ));
  parameter Real External_diameter(unit = "m") = 0.1143 "Pipe external diameter" annotation(
    choices(
      choice = 0.0337 "0.0337 m (DN25)",
      choice = 0.0424 "0.0424 m (DN32)",
      choice = 0.0483 "0.0483 m (DN40)",
      choice = 0.0603 "0.0603 m (DN50)",
      choice = 0.0761 "0.0761 m (DN65)",
      choice = 0.0889 "0.0889 m (DN80)",
      choice = 0.1143 "0.1143 m (DN100)",
      choice = 0.1397 "0.1397 m (DN125)",
      choice = 0.1683 "0.1683 m (DN150)",
      choice = 0.2191 "0.2191 m (DN200)",
      choice = 0.2730 "0.2730 m (DN250)",
      choice = 0.3239 "0.3239 m (DN300)"
    ));
  parameter Real Burial_Depth(unit = "m") = 1.0 "Pipe burial depth" annotation(
    choices(
      choice = 0.5 "0.5 m (50 cm)",
      choice = 1.0 "1.0 m",
      choice = 1.5 "1.5 m",
      choice = 2.0 "2.0 m",
      choice = 2.5 "2.5 m",
      choice = 3.0 "3.0 m",
      choice = 3.5 "3.5 m",
      choice = 4.0 "4.0 m",
      choice = 4.5 "4.5 m",
      choice = 5.0 "5.0 m",
      choice = 5.5 "5.5 m",
      choice = 6.0 "6.0 m"
    ));
  parameter Real Distance_pipes(unit = "m") "Distance between pipes";
  parameter Real Area_pipes(unit = "m2") = pi*((Internal_diameter)^2)/4 "Pipe area";
  
  //Thermic properties
  parameter Real Thickness(unit = "m") = 0.040 "Thickness isolation" annotation(
    choices(
      choice = 0.025 "0.025 m (25 mm)",
      choice = 0.030 "0.030 m (30 mm)",
      choice = 0.035 "0.035 m (35 mm)",
      choice = 0.040 "0.040 m (40 mm)",
      choice = 0.045 "0.045 m (45 mm)",
      choice = 0.050 "0.050 m (50 mm)",
      choice = 0.060 "0.060 m (60 mm)",
      choice = 0.070 "0.070 m (70 mm)",
      choice = 0.080 "0.080 m (80 mm)",
      choice = 0.090 "0.090 m (90 mm)",
      choice = 0.100 "0.100 m (100 mm)",
      choice = 0.110 "0.110 m (110 mm)"
    ));
  parameter Real Heat_Conductivity_Isol(unit = "W/(m.K)") = 0.025 "Heat conductivity isolation";
  parameter Real CpWater(unit = "J/(kg.K)") = 4185 "Specific heat Cp water";
  parameter Real Density_Water(unit = "kg/m3") = 1000 "Density water";
  parameter Real Soil_Thermal_Conductivity(unit = "W/(m.K)") = 1.5 "Soil thermal conductivity" annotation(
    choices(
      choice = 0.4 "0.4 W/(m.K) - Dry sand",
      choice = 0.8 "0.8 W/(m.K) - Dry soil / Dry silt",
      choice = 1.0 "1.0 W/(m.K) - Slightly damp sand",
      choice = 1.5 "1.5 W/(m.K) - Standard damp soil (EN 13941)",
      choice = 2.0 "2.0 W/(m.K) - Wet clay / Saturated soil",
      choice = 2.5 "2.5 W/(m.K) - Rock / Very dense soil"
    ));
  
  
  //Variables
  Real Heat_Transmission_Coefficient(unit = "W/(m2.K)") "Heat transmission of the pipes";
  Real Heat_Loss_per_meter(unit = "W/m") "Heat loss without influence of the other pipes";
  Real Heat_Loss_Total(unit = "W") "Heat loss without influence of the other pipes";
  Real T_Outlet_Pipe(unit = "K", start = 353.15) "Temperature at the outlet of the pipe";
  Real v(unit = "m/s") "speed of the water";
  Real D_casing(unit = "m") "Total external diameter with insulation";
  Real R_isolation(unit = "m.K/W");
  Real R_ground(unit = "m.K/W");
  Real R_self(unit = "m.K/W") "Insulation + ground";
  Real R_mutual(unit = "m.K/W") "Mutual resistance between the two pipes (image method), 0 without interaction";
  Real R_eff(unit = "m.K/W") "Effective resistance including the interaction";
  Real T_eq(unit = "K") "Equivalent ground temperature seen by this pipe";
  Real TNeighbour(unit = "K", start = 333.15, fixed = true) "Lagged temperature of the other pipe";
protected
  Interfaces.RealInput TNeighbour_internal(unit = "K");
public

equation
  Tin = port_in.T;
  port_in.Q_flow = 0;

//Heat transmission of the pipes
  Heat_Transmission_Coefficient = Heat_Conductivity_Isol/Thickness;

//Total external diameter with insulation
  D_casing = External_diameter + 2*Thickness;

//Resistance isolation
  R_isolation = 1/(2*Modelica.Constants.pi*Heat_Conductivity_Isol)*Modelica.Math.log(D_casing/External_diameter);

//Resistance ground
  R_ground = 1/(2*Modelica.Constants.pi*Soil_Thermal_Conductivity)*Modelica.Math.log((4*Burial_Depth)/D_casing);

//Heat loss of the pipe
// Two equal parallel buried pipes, by superposition:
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
  Heat_Loss_per_meter = (Tin - T_eq)/R_eff;
  Heat_Loss_Total = max(m_flow, 1e-4)*CpWater*(Tin - T_Outlet_Pipe);

//Temperature drop along the pipes
  T_Outlet_Pipe = T_eq + (Tin - T_eq)*Modelica.Math.exp(-Pipes_lenght/(max(m_flow, 1e-4)*CpWater*R_eff));

// Speed of the water
  v = max(m_flow, 1e-4)/(Density_Water*Area_pipes);

//HeatPorts connections
  port_out.T = T_Outlet_Pipe;
  
  annotation(
    Icon(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}}), graphics = {Ellipse(origin = {47, -3}, lineColor = {0, 0, 255}, lineThickness = 2, extent = {{-37, 37}, {37, -37}}), Ellipse(origin = {-44, -3}, lineColor = {255, 0, 0}, lineThickness = 2, extent = {{-37, 37}, {37, -37}}), Text(extent = {{-50, 62}, {50, 85}}, textString = "m_flow"), Text( origin = {-38, 4},extent = {{-88, 12}, {-15, 32}}, textString = "IN", horizontalAlignment = TextAlignment.Left), Text(extent = {{-50, -85}, {50, -62}}, textString = "Tground"), Text(origin = {46, 4},extent = {{15, 12}, {88, 32}}, textString = "OUT", horizontalAlignment = TextAlignment.Right)}),
    Diagram);

end Pipes;
