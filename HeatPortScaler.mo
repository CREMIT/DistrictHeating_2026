model HeatPortScaler
  import Modelica.Thermal.HeatTransfer.Interfaces;
  
  parameter Real k = 1.0 "Temperature scaling factor";
  Interfaces.HeatPort_a port_a "Inlet heat port" annotation(
    Placement(transformation(origin = {-100, 0}, extent = {{-10, -10}, {10, 10}}), iconTransformation(origin = {-100, 0}, extent = {{-10, -10}, {10, 10}})));
  Interfaces.HeatPort_b port_b "Outlet heat port" annotation(
    Placement(transformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}}), iconTransformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}})));
  
  
equation
  // Scale temperature (potential variable)
  port_b.T = k * port_a.T;
  
  // Scale heat flow inversely (flow variable)
  port_a.Q_flow + k * port_b.Q_flow = 0;
end HeatPortScaler;

