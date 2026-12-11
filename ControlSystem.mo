model ControlSystem
  import Modelica.Blocks.Interfaces;
  import Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a;
  import Modelica.Blocks.Logical.{Hysteresis,Or};
  // Number of Heatport to control
  parameter Integer n(min = 1) = 2 "Number of control points" annotation(
    Dialog(connectorSizing = true));
  parameter Real T_min(unit = "K", displayUnit = "degC") = 60 + 273.15 "Minimum allowed temperature";
  parameter Real T_max(unit = "K", displayUnit = "degC") = 115 + 273.15 "Maximum allowed temperature";
  parameter Real hysteresis_band(unit = "K", displayUnit = "K") = 0.5 "Half dead-band on T_min and T_max";
  parameter Real t_startup(unit = "s") = 0.0 "Startup grace period (set > 0 to avoid t=0 cold trip)";
  // --- Connectors ---
  HeatPort_a port[n] "HeatPort connected to the pipes (red squares)" annotation(
    Placement(transformation(extent = {{90, -20}, {110, 20}})));
  Interfaces.BooleanOutput turn_on "Signal sent to the pump (pink triangle)" annotation(
    Placement(transformation(origin = {0, 110}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
  // Outings to observe temperatures (blue triangles)
  Interfaces.RealOutput T_measure[n](each unit = "K", each displayUnit = "degC") annotation(
    Placement(transformation(origin = {0, -110}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
  // Internal logic components
  Hysteresis hyst_min[n](each uLow = -hysteresis_band, each uHigh = hysteresis_band, each pre_y_start = false);
  Hysteresis hyst_max[n](each uLow = -hysteresis_band, each uHigh = hysteresis_band, each pre_y_start = false);
  Or port_out_of_bounds[n];
equation
  for i in 1:n loop
// 1. The controller does not consume energy (it simply listens)
    port[i].Q_flow = 0;
// 2. The temperature reading is transmitted to the blue output for observation.
    T_measure[i] = port[i].T;
// 3. Hysteresis logic that reads the port temperature directly
    hyst_min[i].u = T_min - port[i].T;
    hyst_max[i].u = port[i].T - T_max;
// 4. True if sensor i is out of range
    connect(hyst_min[i].y, port_out_of_bounds[i].u1);
    connect(hyst_max[i].y, port_out_of_bounds[i].u2);
  end for;
// 5. Final pump signal
  turn_on = (time < t_startup) or not Modelica.Math.BooleanVectors.anyTrue({port_out_of_bounds[i].y for i in 1:n});
  annotation(
    Icon(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}}), graphics = {Rectangle(fillColor = {240, 240, 240}, fillPattern = FillPattern.Solid, extent = {{-100, 100}, {100, -100}}), Text(origin = {36, 0},extent = {{-90, 30}, {15, -30}}, textString = "Control
System"), Text(extent = {{-50, 68}, {50, 92}}, textString = "ON/OFF"), Text(origin = {106, 46}, extent = {{15, -12}, {86, 12}}, textString = "CAPTORS OUT", horizontalAlignment = TextAlignment.Right)}));
end ControlSystem;
