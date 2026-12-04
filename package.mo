within SmartGridHX;
package HeatExchanger
  "Heat exchanger between the district (primary) network and the house (secondary) network"

  annotation(Icon(graphics={
      Rectangle(extent={{-90,60},{90,-60}}, lineColor={0,0,255},
        fillColor={220,235,255}, fillPattern=FillPattern.Solid),
      Line(points={{-70,40},{-30,-40}}, color={255,0,0}, thickness=2),
      Line(points={{-40,40},{0,-40}}, color={255,0,0}, thickness=2),
      Line(points={{-10,40},{30,-40}}, color={255,0,0}, thickness=2),
      Line(points={{20,40},{60,-40}}, color={0,0,255}, thickness=2),
      Text(extent={{-90,-64},{90,-90}}, textString="HX")}),
    Documentation(info="<html>
<p>The <b>heat exchanger</b> is the interface between the two water networks of
the project:</p>
<ul>
<li><b>Primary network</b> (district): water at about 85 &deg;C coming from the
    plant and the storage, returning at a lower temperature.</li>
<li><b>Secondary network</b> (house circuit): water at a lower temperature that
    feeds the radiators of the building.</li>
</ul>
<p>Both networks are hydraulically independent, which is the reason a heat
exchanger is used instead of connecting the house directly to the district
network.</p>
</html>"));
end HeatExchanger;
