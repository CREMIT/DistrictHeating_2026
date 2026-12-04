within SmartGridHX.Demand;
model BuildingLoads
  "Envelope losses, solar gains and infiltration/ventilation of the Poulsbo house (Task 2)"
  import SI = Modelica.Units.SI;
  import Modelica.Constants.pi;
  import Modelica.Constants.D2R;

  // ---------------------------------------------------------------- Site
  parameter Real latitude(unit = "deg") = 47.7478 "Poulsbo, WA";
  parameter Real dayStart = 1 "Day of year at time = 0 (1 = 1 January)";
  parameter Real rhoGround = 0.2 "Ground albedo (Task 2)";

  // ----------------------------------------------------- Envelope (Table 1)
  // R-values in h.ft2.F/BTU -> m2.K/W (x 0.1761). U = 1/R as in Task 2.
  parameter Real R_roof_IP = 49;
  parameter Real R_wall_IP = 31;
  parameter Real R_floor_IP = 30;
  parameter Real R_win_IP = 3.33;
  final parameter SI.CoefficientOfHeatTransfer URoof = 1/(R_roof_IP*0.1761);
  final parameter SI.CoefficientOfHeatTransfer UWall = 1/(R_wall_IP*0.1761);
  final parameter SI.CoefficientOfHeatTransfer UFloor = 1/(R_floor_IP*0.1761);
  final parameter SI.CoefficientOfHeatTransfer UWin = 1/(R_win_IP*0.1761);

  parameter Real alphaRoof = 0.75 "Solar absorptivity of roofing (assumed)";
  parameter Real alphaWall = 0.60 "Solar absorptivity of siding (assumed)";
  parameter Real SHGC = 0.40 "Window solar heat gain coefficient (assumed)";

  // ------------------------------------------- Surfaces (Table 5, Task 2)
  // 1-8 roofs, 9-20 walls. gamma: 0 = south, +pi/2 = west, -pi/2 = east.
  // A = gross surface area, AWin = glazing in that surface (net opaque = A - AWin).
  parameter Integer nRoof = 8;
  parameter Integer n = 20;
  parameter Real beta[n](each unit = "rad") = {
    0.546302, 0.546302, 0.786843, 0.786843, 0.786843, 0.786843, 0.546302, 0.546302,
    1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57} "Tilt";
  parameter Real gamma[n](each unit = "rad") = {
    -1.57, 1.57, 3.14, 0, 3.14, 0, 3.14, 0,
    3.14, 3.14, -1.57, -1.57, 0, 0, 1.57, 1.57, 2.355, 2.355, 0.785, 0.785} "Azimuth";
  parameter SI.Area A[n] = {
    49.80841, 66.1516, 2.433747, 2.433747, 10.81665, 10.81665, 6.296999, 6.296999,
    32.52375, 39.06, 17.26875, 38.83915, 15.255, 36.45, 19.10971, 14.91908,
    5.77002, 5.449395, 8.47002, 5.449395};
  parameter SI.Area AWin[n] = {
    0, 0, 0, 0, 0, 0, 0, 0,
    3.42, 1.44, 2.7, 6.48, 0.72, 4.05, 5.04, 2.7, 5.4, 2.7, 2.7, 2.7};
  // Binary beam shading (Task 2): beam blocked when the sun is within +-45 deg
  // of the obstruction's azimuth and lower than this elevation. 0 = no obstruction.
  parameter Real shadeSouth[n](each unit = "deg") = {
    0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 74.38459, 62.06839, 62.06839, 62.06839, 62.06839, 62.06839, 62.06839, 62.06839}
    "Neighbouring house to the south";
  parameter Real shadeWest[n](each unit = "deg") = {
    38.46447, 25.96337, 38.46447, 38.46447, 38.46447, 38.46447, 41.86037, 41.86037,
    55.70455, 55.70455, 55.70455, 55.70455, 55.70455, 55.70455, 63.80489, 55.70455,
    68.5755, 61.45083, 68.5755, 61.45083} "Trees to the west";
  final parameter SI.CoefficientOfHeatTransfer UOpaque[n] =
    cat(1, fill(URoof, nRoof), fill(UWall, n - nRoof));
  final parameter Real alphaOpaque[n] = cat(1, fill(alphaRoof, nRoof), fill(alphaWall, n - nRoof));

  // ---------------------------------- Buffer spaces (garage, crawlspace)
  parameter SI.Area AGarageWall = 36.3375 "Table 5";
  parameter SI.Area AGarageCeiling = 3.6 "Table 5";
  parameter SI.Area AFloor = 115 "Ground-floor conditioned area (~half of 230 m2, assumed)";
  parameter SI.TemperatureDifference dTBuffer = 5
    "Unconditioned buffer at T_out + 5 K in winter (ACCA Manual J, Task 2)";

  // ------------------------------------- Infiltration and ventilation
  parameter SI.Volume V = 230*2.5 "Conditioned volume: 2476 ft2 = 230 m2 x 2.5 m (assumed)";
  parameter Real ACH(unit = "1/h") = 0.3 "Infiltration (Task 2)";
  parameter SI.VolumeFlowRate VVent = 0.0294
    "Whole-house ventilation: 0.01*2476 + 7.5*(4+1) = 62 cfm (WA code)";
  parameter Real etaHR = 0 "Heat-recovery efficiency of ventilation (0 = none)";
  parameter SI.Density rhoAir = 1.2;
  parameter SI.SpecificHeatCapacity cpAir = 1005;
  parameter Boolean includeLatent = false
    "Add latent load (only meaningful if indoor air is humidified)";
  parameter Real wOut = 0.0040 "Outdoor humidity ratio, kg/kg (winter, ~88% RH at 4 C)";
  parameter Real wIn = 0.0083 "Indoor humidity ratio, kg/kg (22 C, 50% RH)";
  parameter SI.SpecificEnthalpy hfg = 2.5e6;

  // -------------------------------------------- Beam/diffuse split limits
  parameter Real kTMax = 0.8 "Upper limit of clearness index (Erbs validity)";
  parameter SI.Irradiance DNIMax = 1000 "Cap on derived direct normal irradiance";
  parameter Real alphaMinBeam(unit = "deg") = 10 "Below this sun elevation all radiation is diffuse";

  // ------------------------------------------------------- Connectors
  Modelica.Blocks.Interfaces.RealInput TOut(unit = "K", displayUnit = "degC")
    "Outdoor dry-bulb temperature (WeatherProfile.TOutdoor)"
    annotation(Placement(transformation(extent={{-140,20},{-100,60}})));
  Modelica.Blocks.Interfaces.RealInput GHI(unit = "W/m2")
    "Global horizontal irradiance (WeatherProfile.solarGain)"
    annotation(Placement(transformation(extent={{-140,-60},{-100,-20}})));
  Modelica.Blocks.Interfaces.RealInput windSpeed(unit = "m/s")
    "Wind speed (WeatherProfile.windSpeed), used in h = 2.8 + 3*V"
    annotation(Placement(transformation(extent={{-140,-110},{-100,-70}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPort
    "Indoor air node (connect to the air capacity / radiator)"
    annotation(Placement(transformation(extent={{90,-10},{110,10}})));
  Modelica.Blocks.Interfaces.RealOutput QNet(unit = "W")
    "Net gain to the indoor air (>0 gain, <0 loss)"
    annotation(Placement(transformation(extent={{100,-70},{120,-50}})));

  // -------------------------------------------------------- Variables
  SI.Temperature TIn "Indoor air temperature";
  SI.CoefficientOfHeatTransfer hOut "External surface coefficient, Eq. (3)";
  // Solar geometry
  Real nDay "Day of year (continuous)";
  SI.Angle delta "Solar declination";
  SI.Angle omega "Hour angle (0 at solar noon)";
  Real cosThetaZ "Cosine of solar zenith angle";
  SI.Angle alphaSun "Solar elevation";
  SI.Angle gammaSun "Solar azimuth (0 south, + west)";
  Boolean sunUp;
  // Irradiance components
  SI.Irradiance G0h "Extraterrestrial on horizontal";
  Real kT "Clearness index";
  Real kd "Diffuse fraction (Erbs)";
  SI.Irradiance GDif "Diffuse horizontal";
  SI.Irradiance DNI "Direct normal";
  Real cosTheta[n] "Incidence angle cosine per surface, Eq. (6)";
  Real SF[n] "Beam shading factor (0/1)";
  SI.Irradiance It[n] "Total irradiance on each surface, Eq. (5)";
  // Heat flows (positive = gain to indoor air)
  SI.HeatFlowRate QOpaque[n] "Walls/roofs with sol-air temperature, Eq. (2)";
  SI.HeatFlowRate QWinCond[n] "Window conduction";
  SI.HeatFlowRate QWinSolar[n] "Solar gain through glazing, Eq. (4)";
  SI.HeatFlowRate QRoofs "Sum of roof surfaces";
  SI.HeatFlowRate QWalls "Sum of opaque walls";
  SI.HeatFlowRate QWindowsCond;
  SI.HeatFlowRate QSolarWindows;
  SI.HeatFlowRate QFloor "Floor over crawlspace";
  SI.HeatFlowRate QGarage "Walls/ceiling to garage";
  SI.HeatFlowRate QInf "Infiltration, Eq. (7)";
  SI.HeatFlowRate QVent "Mechanical ventilation, Eq. (8)";
  SI.HeatFlowRate QTransmission "All conduction incl. sol-air effect";
  SI.HeatFlowRate QHeatDemand "Heat needed to hold TIn (>= 0)";
  SI.HeatFlowRate QCoolDemand "Heat to remove to hold TIn (>= 0)";
  final parameter Real UA(unit = "W/K") = sum(UOpaque[i]*(A[i] - AWin[i]) + UWin*AWin[i] for i in 1:n)
    + UFloor*(AFloor + AGarageCeiling) + UWall*AGarageWall
    + rhoAir*cpAir*(ACH*V/3600 + VVent*(1 - etaHR)) "Overall loss coefficient";

protected
  constant Real Gsc = 1367 "Solar constant, W/m2";
  final parameter SI.Angle phi = latitude*D2R;

equation
  TIn = heatPort.T;

  // ---- Surface convection coefficient, Eq. (3). Task 2 used a fixed 3 m/s.
  hOut = 2.8 + 3*windSpeed;

  // ---- Solar position (Duffie & Beckman). Time 0 = midnight solar time.
  nDay = dayStart + time/86400;
  delta = 23.45*D2R*sin(2*pi*(284 + nDay)/365);
  omega = 2*pi*time/86400 - pi;
  cosThetaZ = sin(delta)*sin(phi) + cos(delta)*cos(phi)*cos(omega);
  alphaSun = asin(max(-1, min(1, cosThetaZ)));
  gammaSun = noEvent(sign(sin(omega)))*acos(max(-1, min(1,
    (cosThetaZ*sin(phi) - sin(delta))/(sqrt(max(1e-6, 1 - cosThetaZ^2))*cos(phi)))));
  sunUp = noEvent(alphaSun > alphaMinBeam*D2R);

  // ---- Split GHI into beam and diffuse (Erbs correlation)
  G0h = Gsc*(1 + 0.033*cos(2*pi*nDay/365))*max(0, cosThetaZ);
  kT = noEvent(if sunUp and G0h > 1 then min(GHI/G0h, kTMax) else 0);
  kd = noEvent(if kT <= 0.22 then 1 - 0.09*kT
       elseif kT <= 0.80 then 0.9511 - 0.1604*kT + 4.388*kT^2 - 16.638*kT^3 + 12.336*kT^4
       else 0.165);
  GDif = noEvent(if sunUp then kd*GHI else GHI);
  DNI = noEvent(if sunUp then min((GHI - GDif)/cosThetaZ, DNIMax) else 0);

  // ---- Per surface
  for i in 1:n loop
    cosTheta[i] = sin(delta)*sin(phi)*cos(beta[i])
      - sin(delta)*cos(phi)*sin(beta[i])*cos(gamma[i])
      + cos(delta)*cos(phi)*cos(beta[i])*cos(omega)
      + cos(delta)*sin(phi)*sin(beta[i])*cos(gamma[i])*cos(omega)
      + cos(delta)*sin(beta[i])*sin(gamma[i])*sin(omega);
    SF[i] = noEvent(if (abs(gammaSun) <= pi/4 and alphaSun < shadeSouth[i]*D2R)
                    or (abs(gammaSun - pi/2) <= pi/4 and alphaSun < shadeWest[i]*D2R)
                    then 0 else 1);
    It[i] = DNI*SF[i]*noEvent(max(0, cosTheta[i]))
      + GDif*(1 + cos(beta[i]))/2 + GHI*rhoGround*(1 - cos(beta[i]))/2;
    QOpaque[i] = UOpaque[i]*(A[i] - AWin[i])*(TOut + alphaOpaque[i]*It[i]/hOut - TIn);
    QWinCond[i] = UWin*AWin[i]*(TOut - TIn);
    QWinSolar[i] = SHGC*AWin[i]*It[i];
  end for;

  QRoofs = sum(QOpaque[1:nRoof]);
  QWalls = sum(QOpaque[nRoof + 1:n]);
  QWindowsCond = sum(QWinCond);
  QSolarWindows = sum(QWinSolar);
  QFloor = UFloor*AFloor*(TOut + dTBuffer - TIn);
  QGarage = (UWall*AGarageWall + UFloor*AGarageCeiling)*(TOut + dTBuffer - TIn);

  // ---- Air exchange
  QInf = rhoAir*ACH*V/3600*(cpAir*(TOut - TIn)
         + (if includeLatent then hfg*(wOut - wIn) else 0));
  QVent = rhoAir*VVent*((1 - etaHR)*cpAir*(TOut - TIn)
         + (if includeLatent then hfg*(wOut - wIn) else 0));

  // ---- Balance
  QTransmission = QRoofs + QWalls + QWindowsCond + QFloor + QGarage;
  QNet = QTransmission + QSolarWindows + QInf + QVent;
  heatPort.Q_flow = -QNet;
  QHeatDemand = max(0, -QNet);
  QCoolDemand = max(0, QNet);

  annotation(
    Icon(graphics={
        Polygon(points={{-80,-80},{-80,20},{0,80},{80,20},{80,-80},{-80,-80}},
          lineColor={120,60,20}, fillColor={250,235,210}, fillPattern=FillPattern.Solid),
        Rectangle(extent={{-50,-10},{-15,-45}}, lineColor={0,0,180},
          fillColor={180,220,255}, fillPattern=FillPattern.Solid),
        Rectangle(extent={{15,-10},{50,-45}}, lineColor={0,0,180},
          fillColor={180,220,255}, fillPattern=FillPattern.Solid),
        Text(extent={{-100,-85},{100,-110}}, textString="Loads")}),
    Documentation(info="<html>
<p>External heat gains and losses of the 2476 ft&sup2; house of Task 2, calculated
exactly with the methodology of the report:</p>
<ul>
<li>Eq. (2): opaque surfaces with the <b>sol-air temperature</b>
    <code>T_sol-air = T_amb + alpha*It/h</code>.</li>
<li>Eq. (3): <code>h = 2.8 + 3*Vwind</code> (now with the wind speed of the
    weather block instead of a fixed 3 m/s).</li>
<li>Eq. (4): window conduction plus <code>SHGC*A*It</code>.</li>
<li>Eq. (5): <code>It</code> with beam (shaded by the neighbouring house and the
    trees), isotropic diffuse and ground-reflected components.</li>
<li>Eq. (6): incidence angle on each of the 20 surfaces.</li>
<li>Eqs. (7) and (8): infiltration and mechanical ventilation.</li>
</ul>
<p>The global horizontal irradiance is split into beam and diffuse with the
<b>Erbs correlation</b>, the incidence angle is computed for every facade and
the beam is shaded with the binary rule of the report (blocked when the solar
azimuth is within &plusmn;45&deg; of the obstruction and the elevation is below
the tabulated angle).</p>

<h4>Sign convention</h4>
<p>Every <code>Q</code> is positive when it <b>heats</b> the indoor air.
<code>heatPort.Q_flow = -QNet</code>, so the port <b>absorbs</b> <code>QNet</code>
from the indoor air node. When <code>QNet &gt; 0</code> the house is gaining heat
and needs cooling; when <code>QNet &lt; 0</code> it is losing heat and needs
heating (<code>QHeatDemand = -QNet</code>).</p>

<p>With <code>heatPort</code> connected to a fixed 22 &deg;C source,
<code>QHeatDemand</code> is the instantaneous heating load. With it connected to
a <code>HeatCapacitor</code> the indoor temperature floats freely.</p>

<h4>Assumptions (inherited from Task 2)</h4>
<ul>
<li>Binary (0/1) beam shading and constant albedo 0.2.</li>
<li>Unconditioned garage and crawl space at <code>T_amb + 5 K</code>.</li>
<li>Latent load can be switched on with <code>includeLatent</code>; it uses
    constant humidity ratios, so it does not follow the season.</li>
<li>No thermal mass: the model is a quasi-steady heat balance. The mass is added
    by the <code>HeatCapacitor</code> of the <code>Building</code> model.</li>
</ul>
</html>"));
end BuildingLoads;
