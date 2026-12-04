within SmartGridHX.Demand;
model Building
  "The house: envelope, internal gains, thermal mass, emitter and thermostat"
  import SI = Modelica.Units.SI;

  // ------------------------------------------------------------- Set points
  parameter SI.Temperature TSet = 295.15 "Desired indoor temperature";
  parameter SI.TemperatureDifference thermostatBand = 1
    "Thermostat hysteresis band";

  // ---------------------------------------------------------- Thermal mass
  parameter SI.HeatCapacity CAir = 6.9e5
    "Air of the house: 575 m3 x 1.2 kg/m3 x 1005 J/(kg.K)";
  parameter SI.HeatCapacity CFurniture = 2.5e6
    "Furniture, partitions and internal structure (light-frame house)";
  parameter SI.Temperature TStart = 295.15 "Initial indoor temperature";

  // --------------------------------------------------------------- Emitter
  parameter SI.ThermalConductance UAradiator = 200 "UA of the emitters";
  parameter SI.MassFlowRate mSecondary = 0.1 "Water flow of the house circuit";
  parameter SI.SpecificHeatCapacity cpWater = 4186;

  // ---------------------------------------------------------------- Cooling
  parameter SI.HeatFlowRate QCoolMax = 10e3
    "Cooling capacity available in the house (0 = no cooling at all)";
  parameter SI.ThermalConductance KCool = 20e3 "Gain of the ideal cooling controller";

  // ------------------------------------------------------------ Connectors
  Modelica.Blocks.Interfaces.RealInput TOut(unit = "K", displayUnit = "degC")
    "Outdoor temperature"
    annotation(Placement(transformation(extent={{-160,50},{-120,90}})));
  Modelica.Blocks.Interfaces.RealInput GHI(unit = "W/m2")
    "Global horizontal irradiance"
    annotation(Placement(transformation(extent={{-160,-10},{-120,30}})));
  Modelica.Blocks.Interfaces.RealInput windSpeed(unit = "m/s")
    "Wind speed"
    annotation(Placement(transformation(extent={{-160,-70},{-120,-30}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a fluid
    "Secondary loop water (its temperature is the loop return temperature)"
    annotation(Placement(transformation(extent={{120,-10},{140,10}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a air
    "Indoor air node, exposed for extra gains or an ideal heater in the tests"
    annotation(Placement(transformation(extent={{120,30},{140,50}})));
  Modelica.Blocks.Interfaces.BooleanOutput heatRequest
    "true = the house asks for heat"
    annotation(Placement(transformation(extent={{100,-90},{120,-70}})));

  // --------------------------------------------------------------- Outputs
  Modelica.Blocks.Interfaces.RealOutput TIn(unit = "K", displayUnit = "degC")
    "Indoor air temperature"
    annotation(Placement(transformation(extent={{100,60},{120,80}})));
  Modelica.Blocks.Interfaces.RealOutput QHeatDemand(unit = "W")
    "Instantaneous heating demand of the envelope"
    annotation(Placement(transformation(extent={{100,20},{120,40}})));
  Modelica.Blocks.Interfaces.RealOutput QCoolDemand(unit = "W")
    "Instantaneous cooling demand of the envelope"
    annotation(Placement(transformation(extent={{100,-40},{120,-20}})));
  Modelica.Blocks.Interfaces.RealOutput QCoolDelivered(unit = "W")
    "Cooling actually removed from the air by the ideal cooler"
    annotation(Placement(transformation(extent={{100,-120},{120,-100}})));

  // ------------------------------------------------------------- Sub-models
  BuildingLoads envelope
    annotation(Placement(transformation(extent={{-70,30},{-30,70}})));
  InternalGains gains
    annotation(Placement(transformation(extent={{-70,-50},{-30,-10}})));
  Radiator radiator(
    final UA = UAradiator,
    final m_flow = mSecondary,
    final cp = cpWater)
    annotation(Placement(transformation(extent={{30,-50},{70,-10}})));
  Thermostat thermostat(final TSet = TSet, final band = thermostatBand)
    annotation(Placement(transformation(extent={{30,-90},{70,-70}})));
  Modelica.Thermal.HeatTransfer.Components.HeatCapacitor airMass(
    final C = CAir + CFurniture,
    final T(start = TStart, fixed = true)) "Indoor air plus furniture"
    annotation(Placement(transformation(extent={{-10,-20},{10,0}})));
  // Ideal cooler: represents the cooling that the district cooling network
  // (or a local chiller) must supply. It is a boundary condition, not a model
  // of the cooling equipment.
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow idealCooler
    annotation(Placement(transformation(extent={{-70,-90},{-50,-70}})));
  Modelica.Blocks.Sources.RealExpression coolCommand(y = -QCoolDelivered)
    annotation(Placement(transformation(extent={{-110,-90},{-90,-70}})));

  // ------------------------------------------------------------- Variables
  SI.HeatFlowRate QInternalGains "Total internal gain";
  SI.HeatFlowRate QRad "Heat delivered by the emitter";

equation
  TIn = airMass.T;
  QInternalGains = gains.QTotal;
  QRad = radiator.QRad;
  QHeatDemand = envelope.QHeatDemand;
  QCoolDemand = envelope.QCoolDemand;

  // Ideal cooler: proportional control above the comfort limit, with a
  // capacity limit. QCoolMax = 0 disables it completely.
  QCoolDelivered = min(QCoolMax, max(0, KCool*(TIn - (TSet + thermostatBand/2))));

  // --- One single indoor air node: everything exchanges heat with it.
  connect(envelope.heatPort, airMass.port);
  connect(gains.heatPort, airMass.port);
  connect(radiator.air, airMass.port);
  connect(air, airMass.port);
  connect(coolCommand.y, idealCooler.Q_flow);
  connect(idealCooler.port, airMass.port);

  // --- Weather boundary conditions.
  connect(TOut, envelope.TOut);
  connect(GHI, envelope.GHI);
  connect(windSpeed, envelope.windSpeed);

  // --- Water side: this port is the radiator connection to the secondary loop.
  connect(fluid, radiator.fluid);

  // --- Control: thermostat watches the room, commands the heat exchanger.
  connect(TIn, thermostat.TIn);
  connect(thermostat.heatRequest, heatRequest);

  annotation(
    Icon(graphics={
        Polygon(points={{-70,-60},{-70,30},{0,80},{70,30},{70,-60},{-70,-60}},
          lineColor={120,60,20}, fillColor={250,235,210}, fillPattern=FillPattern.Solid),
        Rectangle(extent={{-40,0},{-10,-35}}, lineColor={0,0,180},
          fillColor={180,220,255}, fillPattern=FillPattern.Solid),
        Rectangle(extent={{10,0},{40,-35}}, lineColor={0,0,180},
          fillColor={180,220,255}, fillPattern=FillPattern.Solid),
        Text(extent={{-80,-64},{80,-90}}, textString="Building")}),
    Documentation(info="<html>
<p>Complete model of the house. It groups, around <b>one indoor air node</b>:</p>
<ul>
<li><code>envelope</code> (<code>BuildingLoads</code>): conduction, solar gains,
    infiltration and ventilation;</li>
<li><code>gains</code> (<code>InternalGains</code>): people, lights and
    equipment;</li>
<li><code>radiator</code>: transfers heat from the secondary loop to the air;</li>
<li><code>idealCooler</code>: removes the excess heat in summer (see below);</li>
<li><code>airMass</code>: one <code>HeatCapacitor</code> with the air of the
    house plus the furniture and internal structure;</li>
<li><code>thermostat</code>: reads <code>TIn</code> and produces
    <code>heatRequest</code>.</li>
</ul>

<h4>Energy balance of the air node</h4>
<p><code>(CAir + CFurniture) * dTIn/dt =
 QRad + QInternalGains - QNet_envelope - QCoolDelivered</code></p>
<p>which is exactly the balance that Modelica builds automatically from the
connected HeatPorts, because <code>BuildingLoads</code> sets
<code>heatPort.Q_flow = -QNet</code> and <code>InternalGains</code> sets
<code>heatPort.Q_flow = -QTotal</code>.</p>

<h4>The ideal cooler (cold side of the project)</h4>
<p>Poulsbo has a real cooling demand in summer (solar gains through the
windows). If the house is only heated, its temperature runs away in July and
the comfort indicator becomes meaningless. The block
<code>idealCooler</code> closes that gap with a <b>boundary condition</b>:</p>
<p><code>QCoolDelivered = min(QCoolMax,
 max(0, KCool*(TIn - (TSet + band/2))))</code></p>
<p>It removes heat from the air as soon as the room goes above the set point,
with a capacity limit <code>QCoolMax</code>. It is <b>not</b> a model of a
chiller: it represents the cooling that the district cooling network (or a
local heat pump) has to provide. The output <code>QCoolDelivered</code> is
therefore the <b>cooling demand that the cold side of the smart grid must
satisfy</b>.</p>
<p>Set <code>QCoolMax = 0</code> to switch the cooling off and see the
free-running summer temperature.</p>

<h4>Why a thermal mass</h4>
<p>Without <code>airMass</code> the indoor temperature would be an algebraic
variable and the thermostat would chatter. With the mass, the temperature moves
at about 1.5 K/h under full heating power, which is realistic for a
well-insulated light-frame house and gives on/off cycles of the order of one
hour.</p>

<p><code>CFurniture</code> is a tuning parameter: increase it to make the house
slower (and the on/off cycles longer), decrease it to make it faster.</p>

<h4>Ports</h4>
<ul>
<li><code>fluid</code>: the secondary loop, i.e. the return water of the house
    circuit;</li>
<li><code>TOut</code>, <code>GHI</code>, <code>windSpeed</code>: weather;</li>
<li><code>heatRequest</code>: Boolean command for the heat exchanger;</li>
<li><code>TIn</code>, <code>QHeatDemand</code>, <code>QCoolDemand</code>:
    monitoring outputs.</li>
</ul>
</html>"));
end Building;
