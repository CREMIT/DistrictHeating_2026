within SmartGridHX.HeatExchanger;
block HXController
  "Control logic of the heat exchanger: heat request, district availability and minimum approach"
  import SI = Modelica.Units.SI;

  parameter SI.TemperatureDifference dTmin = 2
    "Minimum (T_primary - T_secondary) to allow heat transfer";
  parameter Boolean requireDistrict = true
    "If true, the district network must be available (districtAvailable input)";

  Modelica.Blocks.Interfaces.BooleanInput heatRequest
    "From the building thermostat"
    annotation(Placement(transformation(extent={{-140,40},{-100,80}})));
  Modelica.Blocks.Interfaces.BooleanInput districtAvailable
    "From the heat supply / storage (true = water at supply temperature)"
    annotation(Placement(transformation(extent={{-140,-60},{-100,-20}})));
  Modelica.Blocks.Interfaces.RealInput TDistrictSupply(final unit = "K", displayUnit = "degC")
    "District supply temperature"
    annotation(Placement(transformation(extent={{-140,10},{-100,30}})));
  Modelica.Blocks.Interfaces.RealInput THouseReturn(final unit = "K", displayUnit = "degC")
    "House return temperature"
    annotation(Placement(transformation(extent={{-140,-30},{-100,-10}})));
  Modelica.Blocks.Interfaces.BooleanOutput enable
    "Command sent to the heat exchanger"
    annotation(Placement(transformation(extent={{100,-10},{120,10}})));

equation
  enable = heatRequest
           and ((not requireDistrict) or districtAvailable)
           and (TDistrictSupply - THouseReturn > dTmin);

  annotation(
    Icon(graphics={
        Rectangle(extent={{-90,90},{90,-90}}, lineColor={0,0,180},
          fillColor={240,240,255}, fillPattern=FillPattern.Solid),
        Text(extent={{-80,50},{80,10}}, textString="&amp;"),
        Text(extent={{-90,-92},{90,-118}}, textString="HX control")}),
    Documentation(info="<html>
<p>Boolean control logic of the heat exchanger. The exchanger transfers heat only
if <b>all</b> of the following are true:</p>
<ol>
<li><code>heatRequest</code>: the building thermostat still needs heat;</li>
<li><code>districtAvailable</code>: the district network is at supply
    temperature (the plant is running or the storage is charged). Set
    <code>requireDistrict = false</code> to ignore this signal;</li>
<li><code>T_primary - T_secondary &gt; dTmin</code>: there is a useful
    temperature difference, so the exchanger does not try to transfer heat from
    a colder district network into a warmer house circuit.</li>
</ol>
<p>The output <code>enable</code> is wired to the <code>enable</code> input of
the <code>HeatExchanger</code>. Using a separate block keeps the exchanger
purely physical and makes the control strategy easy to change (for instance, to
add a night setback or a maximum return-temperature limit).</p>
<p>If you do not want to model the district availability yet, connect
<code>districtAvailable</code> to a constant <code>true</code>
(<code>Modelica.Blocks.Sources.BooleanConstant</code>).</p>
</html>"));
end HXController;
