within SmartGridHX.Demand;
model InternalGains
  "Occupants, lighting and equipment gains with the weekly schedule of Task 2"
  import SI = Modelica.Units.SI;

  // ------------------------------------------------------------ Occupants
  parameter Integer nPersons = 4 "People living in the house";
  parameter SI.HeatFlowRate QPersonMale = 130 "Sedentary adult male";
  parameter SI.HeatFlowRate QPersonFemale = 115 "Sedentary adult female";
  final parameter SI.HeatFlowRate QAllPersons =
    QPersonMale + (nPersons - 1)*QPersonFemale "All occupants at home";
  parameter SI.HeatFlowRate QFewerPersons = 360
    "3 occupants (weekend 13-15 h, Task 2 Table 8)";

  // ------------------------------------------------------------- Lighting
  parameter SI.HeatFlowRate QLighting = 389.74
    "Lighting when on: 4.95 W/m2 * 78.73 m2 of illuminated rooms, Eq. (9)";

  // ------------------------------------------------------------ Equipment
  parameter SI.HeatFlowRate QFridge = 669.6 "Refrigerator, always on";
  parameter SI.HeatFlowRate QComputers = 270
    "Master-bedroom computers, on when somebody is at home";
  parameter SI.HeatFlowRate QStove = 2200 "Stove, only during the cooking hour";

  // ------------------------------------------------------------- Schedule
  parameter Integer dayOffset = 0
    "0 = time 0 is a Monday; 1 = time 0 is a Sunday ... (affects the week-end pattern)";

  // ------------------------------------------------------------ Connectors
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPort
    "Indoor air node"
    annotation(Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Blocks.Interfaces.RealOutput QOccupants(unit = "W")
    "Gain from the occupants"
    annotation(Placement(transformation(extent={{100,50},{120,70}})));
  Modelica.Blocks.Interfaces.RealOutput QLightingOut(unit = "W")
    "Gain from lighting"
    annotation(Placement(transformation(extent={{100,10},{120,30}})));
  Modelica.Blocks.Interfaces.RealOutput QEquipmentOut(unit = "W")
    "Gain from equipment"
    annotation(Placement(transformation(extent={{100,-30},{120,-10}})));
  Modelica.Blocks.Interfaces.RealOutput QTotal(unit = "W")
    "Total internal gain delivered to the indoor air"
    annotation(Placement(transformation(extent={{100,-70},{120,-50}})));

  // ------------------------------------------------------------ Variables
  Real hourOfDay "Hour of the day, 0...24";
  Integer dayOfWeek "0 = Monday ... 6 = Sunday";
  Boolean weekend;
  Boolean peopleHome;
  Boolean reducedOccupancy "Only 3 people at home";
  Boolean lightsOn;
  Boolean stoveOn;

equation
  hourOfDay = (time - 86400*floor(time/86400))/3600;
  dayOfWeek = mod(integer(time/86400) + dayOffset, 7);
  weekend = dayOfWeek >= 5;

  // ---- Task 2, Table 2 (week) and Table 3 (week-end)
  //      Week:     people at home 00-07 and 17-24 (out 07-17)
  //      Week-end: people at home 00-18 and 20-24 (out 18-20)
  peopleHome = if weekend then (hourOfDay < 18 or hourOfDay >= 20)
               else (hourOfDay < 7 or hourOfDay >= 17);
  reducedOccupancy = weekend and hourOfDay >= 13 and hourOfDay < 15;

  //      Week:     lights 06-07 and 17-24 | Week-end: lights 11-18 and 20-24
  lightsOn = if weekend then ((hourOfDay >= 11 and hourOfDay < 18) or hourOfDay >= 20)
             else (hourOfDay >= 17 or (hourOfDay >= 6 and hourOfDay < 7));

  //      Week:     cooking 19-20 | Week-end: cooking 11-12
  stoveOn = if weekend then (hourOfDay >= 11 and hourOfDay < 12)
            else (hourOfDay >= 19 and hourOfDay < 20);

  // ---- Gains
  QOccupants = if peopleHome then (if reducedOccupancy then QFewerPersons else QAllPersons) else 0;
  QLightingOut = if lightsOn then QLighting else 0;
  QEquipmentOut = QFridge
    + (if peopleHome then QComputers else 0)
    + (if stoveOn then QStove else 0);
  QTotal = QOccupants + QLightingOut + QEquipmentOut;

  // heatPort.Q_flow > 0 means "heat goes into this block"; the gains go into
  // the air, i.e. they leave this block, so Q_flow is negative.
  heatPort.Q_flow = -QTotal;

  annotation(
    Icon(graphics={
        Rectangle(extent={{-80,80},{80,-80}}, lineColor={0,120,0},
          fillColor={235,255,235}, fillPattern=FillPattern.Solid),
        Ellipse(extent={{-20,40},{20,0}}, lineColor={0,120,0},
          fillColor={255,255,255}, fillPattern=FillPattern.Solid),
        Line(points={{0,20},{0,-20}}, color={0,120,0}, thickness=2),
        Line(points={{-30,-20},{30,-20}}, color={0,120,0}, thickness=2),
        Line(points={{-30,-40},{30,-40}}, color={0,120,0}, thickness=2),
        Text(extent={{-80,-50},{80,-72}}, textString="Gains")}),
    Documentation(info="<html>
<p>Internal gains of the house, with the occupancy patterns of Task 2
(Tables 2 and 3) and the ASHRAE values used in the report:</p>
<table border=\"1\" cellspacing=\"0\" cellpadding=\"2\">
<tr><th>Term</th><th>Value</th><th>When</th></tr>
<tr><td>Occupants</td><td>475 W (130 + 3x115)</td>
    <td>week 00-07 &amp; 17-24, week-end 00-18 &amp; 20-24</td></tr>
<tr><td>Occupants</td><td>360 W (3 people)</td><td>week-end 13-15</td></tr>
<tr><td>Lighting</td><td>389.74 W</td><td>week 06-07 &amp; 17-24, week-end 11-18 &amp; 20-24</td></tr>
<tr><td>Refrigerator</td><td>669.6 W</td><td>always</td></tr>
<tr><td>Computers</td><td>270 W</td><td>when somebody is at home</td></tr>
<tr><td>Stove</td><td>2200 W</td><td>week 19-20, week-end 11-12</td></tr>
</table>

<p><b>Note on the data.</b> Table 8 of the report (hourly results) is not
perfectly consistent with Tables 2 and 3: it applies the lighting gain from
12:00 to 22:00 and the stove at a different hour. This block follows the
schedules of <b>Tables 2 and 3</b>, which are the data actually specified. If
you need to reproduce Table 8 exactly, change the hour ranges in the equations
below.</p>

<h4>Implementation</h4>
<p>The time signal is converted into <code>hourOfDay</code> and
<code>dayOfWeek</code>. The Booleans <code>peopleHome</code>,
<code>lightsOn</code> and <code>stoveOn</code> are step functions, so the model
generates a few events every day (this is intended: the gains are
discontinuous). The gains enter the air node through <code>heatPort</code>
with <code>Q_flow = -QTotal</code>, consistently with
<code>BuildingLoads</code>.</p>
</html>"));
end InternalGains;
