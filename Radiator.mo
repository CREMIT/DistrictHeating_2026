within SmartGridHX.Demand;
model Radiator
  "Water-to-air emitter that delivers the heat of the secondary loop to the room"
  import SI = Modelica.Units.SI;

  parameter SI.ThermalConductance UA = 200
    "UA of the emitter (all radiators / floor heating of the house)";
  parameter SI.MassFlowRate m_flow = 0.1 "Water flow rate of the house circuit";
  parameter SI.SpecificHeatCapacity cp = 4186 "Specific heat capacity of water";
  final parameter SI.ThermalConductance C = max(m_flow, 1e-4)*cp
    "Capacity rate of the water stream, W/K";
  // Q = UA*(T_mean - T_air) with T_mean = T_return + Q/(2*C)  =>
  // Q = UA*(T_return - T_air) / (1 - UA/(2*C)).  The factor cannot be <= 0.
  final parameter Real flowFactor = max(0.15, 1 - UA/(2*C))
    "Correction that accounts for the water temperature drop inside the emitter";

  // ------------------------------------------------------------ Connectors
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a fluid
    "Secondary loop water (the node temperature is the return temperature)"
    annotation(Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a air
    "Indoor air"
    annotation(Placement(transformation(extent={{90,-10},{110,10}})));

  // ------------------------------------------------------------ Variables
  SI.HeatFlowRate QRad "Heat delivered to the room";
  SI.Temperature TSupply "Water temperature at the emitter inlet";
  SI.Temperature TReturn "Water temperature at the emitter outlet";

equation
  TReturn = fluid.T;
  QRad = UA*(TReturn - air.T)/flowFactor;
  TSupply = TReturn + QRad/C;

  // The loop loses QRad, the room gains QRad.
  fluid.Q_flow = QRad;
  air.Q_flow = -QRad;

  annotation(
    Icon(graphics={
        Rectangle(extent={{-60,60},{60,-60}}, lineColor={120,60,20},
          fillColor={230,230,230}, fillPattern=FillPattern.Solid),
        Line(points={{-45,50},{-45,-50}}, color={200,60,60}, thickness=2),
        Line(points={{-27,50},{-27,-50}}, color={200,60,60}, thickness=2),
        Line(points={{-9,50},{-9,-50}}, color={200,60,60}, thickness=2),
        Line(points={{9,50},{9,-50}}, color={200,60,60}, thickness=2),
        Line(points={{27,50},{27,-50}}, color={200,60,60}, thickness=2),
        Line(points={{45,50},{45,-50}}, color={200,60,60}, thickness=2),
        Text(extent={{-90,-62},{90,-88}}, textString="Radiator")}),
    Documentation(info="<html>
<p>Lumped model of the heat emitter (radiators or floor heating) of the house.
It couples the <b>secondary loop</b> to the <b>indoor air</b>.</p>

<h4>Equations</h4>
<p>The emitter is characterised by its UA and by the water flow rate:</p>
<p><code>Q = m_flow*cp*(T_supply - T_return)</code> &nbsp; (energy given up by the water)</p>
<p><code>Q = UA*(T_mean - T_air)</code> with
<code>T_mean = (T_supply + T_return)/2</code> &nbsp; (heat given to the room)</p>
<p>Eliminating <code>T_supply</code> and <code>T_mean</code>:</p>
<p><code>Q = UA*(T_return - T_air) / (1 - UA/(2*m_flow*cp))</code></p>
<p>and the water temperatures follow from
<code>T_supply = T_return + Q/(m_flow*cp)</code>.</p>

<h4>Why the correction factor</h4>
<p>If the flow is reduced, the water cools down more inside the emitter, the mean
water temperature drops and the emitter delivers <b>less</b> heat even at the same
return temperature. The factor <code>1/(1 - UA/(2*C))</code> reproduces that
effect exactly for a linear emitter. With the default values
(<code>UA = 200 W/K</code>, <code>m_flow = 0.1 kg/s</code>) it is 1.31.</p>

<p>If <code>UA/(2*C)</code> approaches 1 the water would leave the emitter below
room temperature, which is not physical; the factor is therefore clipped at
<code>0.15</code> (i.e. at most 6.7 times the nominal UA). Increase the flow
rate instead of relying on that clip.</p>

<h4>Ports</h4>
<p><code>fluid</code> is connected to the secondary loop node, whose temperature
is the <b>return</b> temperature of the house circuit. <code>air</code> is
connected to the indoor air node of the <code>Building</code> model.</p>
</html>"));
end Radiator;
