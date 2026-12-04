within SmartGridHX.Demand;
block Thermostat
  "On/off room thermostat with hysteresis; its output commands the heat exchanger"
  import SI = Modelica.Units.SI;

  parameter SI.Temperature TSet = 295.15 "Desired indoor temperature (22 degC)";
  parameter SI.TemperatureDifference band = 1
    "Total hysteresis band, K (switching at TSet +- band/2)";

  Modelica.Blocks.Interfaces.RealInput TIn(final unit = "K", displayUnit = "degC")
    "Indoor air temperature"
    annotation(Placement(transformation(extent={{-140,-20},{-100,20}})));
  Modelica.Blocks.Interfaces.BooleanOutput heatRequest
    "true = the house needs heat"
    annotation(Placement(transformation(extent={{100,-10},{120,10}})));

  Modelica.Blocks.Logical.Hysteresis hysteresis(
    final uLow = TSet - band/2,
    final uHigh = TSet + band/2)
    annotation(Placement(transformation(extent={{-40,-10},{-20,10}})));

equation
  connect(TIn, hysteresis.u);
  // The hysteresis block is "true" when the room is too warm, so the heat
  // request is its negation.
  heatRequest = not hysteresis.y;

  annotation(
    Icon(graphics={
        Rectangle(extent={{-80,60},{80,-60}}, lineColor={0,0,180},
          fillColor={235,235,255}, fillPattern=FillPattern.Solid),
        Text(extent={{-60,20},{60,-20}}, textString="TSet"),
        Text(extent={{-90,-64},{90,-90}}, textString="Thermostat")}),
    Documentation(info="<html>
<p>Two-position (on/off) thermostat with a hysteresis band. It is the only
controller of the house: as soon as the room reaches the set point the heating
is switched off, and it is switched on again when the temperature falls below
<code>TSet - band/2</code>.</p>

<p><code>heatRequest</code> is a <code>BooleanOutput</code> that is wired to the
<code>HeatExchanger</code> (directly or through the
<code>HXController</code>), exactly as suggested in the course notes: instead of
waiting for the heat exchanger to notice that the return water has warmed up,
the house tells it explicitly to stop transferring heat.</p>

<p>The hysteresis band controls how often the system switches. With a band of
1 K and the thermal mass of the <code>Building</code> model, one cycle takes of
the order of one hour. A band that is too small produces very many events and
slows down the simulation.</p>
</html>"));
end Thermostat;
