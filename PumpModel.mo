model PumpModel
  
  import Modelica.Blocks.Interfaces;
 
  // Fix mass flow of the pump
  parameter Real m_flow_nominal(unit = "kg/s") = 24;

  //Inlet
  Interfaces.BooleanInput turn_on "Signal from Control System" annotation(
    Placement(transformation(origin = {-110, 0}, extent = {{-10, -10}, {10, 10}})));
 
  //Outlet
  Interfaces.RealOutput m_flow(unit = "kg/s", start = m_flow_nominal) "Output mass flow" annotation(
    Placement(transformation(origin = {110, 0}, extent = {{-10, -10}, {10, 10}})));

equation
  m_flow = if turn_on then m_flow_nominal else 0.0;
  
  annotation(
    Icon(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}}), graphics = {Ellipse(fillColor = {134, 180, 255}, fillPattern = FillPattern.Solid, extent = {{-100, 100}, {100, -100}}), Polygon(origin = {6, -62}, lineThickness = 1, points = {{94, 62}, {-6, 162}, {-6, -38}, {94, 62}}), Text(origin = {-110, 8}, extent = {{-95, 14}, {-10, 36}}, textString = "ON/OFF", horizontalAlignment = TextAlignment.Left), Text(origin = {68, 0},extent = {{10, 14}, {95, 36}}, textString = "m_flow", horizontalAlignment = TextAlignment.Right)}));

end PumpModel;
