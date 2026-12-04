within SmartGridHX.HeatExchanger;
model HeatExchanger
  "Counterflow water-to-water heat exchanger, epsilon-NTU, with on/off control"
  import SI = Modelica.Units.SI;

  // ------------------------------------------------------------- Geometry
  parameter SI.ThermalConductance UA = 250
    "Overall conductance UA of the exchanger, W/K";
  parameter SI.MassFlowRate m_flowPrimary = 0.1 "Primary (district) water flow";
  parameter SI.MassFlowRate m_flowSecondary = 0.1 "Secondary (house) water flow";
  parameter SI.SpecificHeatCapacity cpPrimary = 4186 "Water";
  parameter SI.SpecificHeatCapacity cpSecondary = 4186 "Water";

  // ------------------------------------------------ Derived (final) values
  final parameter SI.ThermalConductance C1 = max(m_flowPrimary, 1e-4)*cpPrimary
    "Capacity rate of the primary stream";
  final parameter SI.ThermalConductance C2 = max(m_flowSecondary, 1e-4)*cpSecondary
    "Capacity rate of the secondary stream";
  final parameter SI.ThermalConductance Cmin = min(C1, C2);
  final parameter SI.ThermalConductance Cmax = max(C1, C2);
  final parameter Real Cr = Cmin/Cmax "Capacity ratio";
  final parameter Real NTU = UA/Cmin "Number of transfer units";
  final parameter Real epsilon = SmartGridHX.Utilities.counterflowEffectiveness(NTU, Cr)
    "Effectiveness of the counterflow exchanger";
  final parameter SI.Power QDesign = epsilon*Cmin*40
    "Duty for a 40 K approach (only a reference value)";

  // ------------------------------------------------------------ Connectors
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a primary
    "Primary network at the heat exchanger inlet (district supply)"
    annotation(Placement(transformation(extent={{-110,30},{-90,50}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a secondary
    "Secondary network at the heat exchanger inlet (house return)"
    annotation(Placement(transformation(extent={{90,-50},{110,-30}})));
  Modelica.Blocks.Interfaces.BooleanInput enable
    "true = transfer heat (from the building thermostat / HX controller)"
    annotation(Placement(transformation(extent={{-20,-110},{0,-90}})));

  // ------------------------------------------------------------- Variables
  SI.HeatFlowRate Q "Heat transferred, >0 from the primary to the secondary";
  Boolean active "The exchanger is transferring heat";
  SI.Power QCapacity "eps*Cmin*(T_prim,in - T_sec,in) before the on/off decision";

  // --------------------------------------------------------------- Outputs
  Modelica.Blocks.Interfaces.RealOutput TPrimarySupply(
    final unit = "K",
    displayUnit = "degC") "Primary inlet temperature"
    annotation(Placement(transformation(extent={{-20,90},{0,110}})));
  Modelica.Blocks.Interfaces.RealOutput TPrimaryReturn(
    final unit = "K",
    displayUnit = "degC") "Primary outlet temperature (district return)"
    annotation(Placement(transformation(extent={{20,90},{40,110}})));
  Modelica.Blocks.Interfaces.RealOutput TSecondaryReturn(
    final unit = "K",
    displayUnit = "degC") "Secondary inlet temperature (house return)"
    annotation(Placement(transformation(extent={{-40,-110},{-20,-90}})));
  Modelica.Blocks.Interfaces.RealOutput TSecondarySupply(
    final unit = "K",
    displayUnit = "degC") "Secondary outlet temperature (house supply)"
    annotation(Placement(transformation(extent={{0,-110},{20,-90}})));

equation
  TPrimarySupply = primary.T;
  TSecondaryReturn = secondary.T;

  // ---- Duty: effectiveness-NTU with the two inlet temperatures.
  //      The secondary inlet is the return water of the house circuit, the
  //      primary inlet is the district supply.
  QCapacity = epsilon*Cmin*(TPrimarySupply - TSecondaryReturn);
  active = enable;
  Q = if active then max(0, QCapacity) else 0;

  // ---- Energy balance of each side (steady state, no storage).
  TPrimaryReturn = TPrimarySupply - Q/C1;
  TSecondarySupply = TSecondaryReturn + Q/C2;

  // ---- Ports: the primary node loses Q, the secondary node gains Q.
  primary.Q_flow = Q;
  secondary.Q_flow = -Q;

  annotation(
    Icon(graphics={
        Rectangle(extent={{-70,50},{70,-50}}, lineColor={0,0,255}, lineWidth=1.5,
          fillColor={220,235,255}, fillPattern=FillPattern.Solid),
        Line(points={{-60,35},{-20,-35}}, color={255,0,0}, thickness=2),
        Line(points={{-40,35},{0,-35}}, color={255,0,0}, thickness=2),
        Line(points={{-20,35},{20,-35}}, color={255,0,0}, thickness=2),
        Line(points={{0,35},{40,-35}}, color={0,0,255}, thickness=2),
        Line(points={{20,35},{60,-35}}, color={0,0,255}, thickness=2),
        Line(points={{-100,40},{-70,40}}, color={255,0,0}, thickness=2),
        Line(points={{70,-40},{100,-40}}, color={0,0,255}, thickness=2),
        Text(extent={{-70,70},{70,54}}, textString="HX"),
        Text(extent={{-100,-60},{100,-88}}, textString="eps-NTU")}),
    Documentation(info="<html>
<h3>Model</h3>
<p>Counterflow water-to-water heat exchanger described with the
<b>effectiveness-NTU</b> method:</p>
<p><code>NTU = UA/Cmin</code>, &nbsp; <code>Cr = Cmin/Cmax</code></p>
<p><code>eps = (1 - exp(-NTU*(1-Cr))) / (1 - Cr*exp(-NTU*(1-Cr)))</code></p>
<p><code>Q = eps * Cmin * (T_prim,in - T_sec,in)</code></p>
<p>and then each side is closed with its own energy balance:</p>
<p><code>T_prim,out = T_prim,in - Q/(m_prim*cp_prim)</code></p>
<p><code>T_sec,out = T_sec,in + Q/(m_sec*cp_sec)</code></p>

<h3>Ports and the loop convention</h3>
<p>The exchanger has <b>two</b> HeatPorts, one per network, and the ports see the
<b>inlet</b> temperature of each network:</p>
<ul>
<li><code>primary</code>: the district supply, i.e. the temperature of the
    primary loop node (about 85 &deg;C);</li>
<li><code>secondary</code>: the return water of the house circuit, i.e. the
    temperature of the secondary loop node (the coldest point of that loop).</li>
</ul>
<p>This is the reason the counterflow formula can be applied directly, with no
additional correction: the two ports <i>are</i> the two cold/hot inlets of the
exchanger.</p>
<p>The outlet temperatures are <b>outputs</b> of the model
(<code>TPrimaryReturn</code>, <code>TSecondarySupply</code>). They are the
values that the plant and the emitter will see, and they are the numbers to
report (return temperature of the district network, supply temperature of the
house circuit).</p>

<h3>On/off control</h3>
<p>When <code>enable = false</code> the exchanger stops transferring heat:
<code>Q = 0</code> and both sides keep their inlet temperature. The secondary
water then cools down through the radiator and the pipe losses, and the primary
return temperature rises to the district supply temperature. This is exactly
the behaviour described in the course notes.</p>
<p>The input must be connected. Use a
<code>Modelica.Blocks.Sources.BooleanConstant(y = true)</code> when the
exchanger has to be permanently active.</p>

<h3>Sizing</h3>
<p>Use <code>SmartGridHX.Utilities.effectivenessNTU</code> to obtain the UA for a
given design duty. Example: 6 kW, <code>Cmin = 418.6 W/K</code>,
<code>T_prim,in = 85 &deg;C</code>, <code>T_sec,in = 45 &deg;C</code>:</p>
<pre>
eps = Q/(Cmin*(85-45)) = 6000/(418.6*40) = 0.358
NTU = effectivenessNTU(0.358, 1.0) = 0.558
UA  = NTU*Cmin = 234 W/K
</pre>

<h3>Assumptions</h3>
<ul>
<li>Steady state (no thermal inertia of the exchanger). Its water volume is
    small compared with the loop volumes, so this is acceptable.</li>
<li>Constant UA: no fouling, no dependence on the flow regime.</li>
<li>No pressure drop and no hydraulic coupling between the two networks.</li>
<li><code>Q</code> is clipped at zero, so the exchanger never works in reverse
    (it would if the house circuit were hotter than the district supply).</li>
</ul>
</html>"));
end HeatExchanger;
