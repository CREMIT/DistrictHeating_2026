package SmartGridHX
  "Demand-side models and heat exchanger of the Smart District Heating and Cooling project"

package Demand "Building demand: weather, envelope, internal gains, emitter, thermostat and the building model"
    model WeatherProfile "Periodic outdoor temperature, global horizontal irradiance, wind speed and ground temperature profile"
      import SI = Modelica.Units.SI;
      import Modelica.Constants.pi;
      // ------------------------------------------------------------------ Climate
      parameter SI.Temperature TMean = 278.15 "Annual mean outdoor temperature (Poulsbo ~10.7 degC => 283.85 K)";
      parameter SI.TemperatureDifference TDailyAmplitude = 5 "Daily outdoor-temperature swing (peak-to-mean)";
      parameter SI.TemperatureDifference TSeasonAmplitude = 10 "Seasonal outdoor-temperature swing (peak-to-mean)";
      parameter SI.Time tWarmest = 200*86400 "Time of the warmest day, counted from simulation start";
      // ------------------------------------------------------------ Ground profile
      parameter SI.Length depth = 1.5 "Depth below the ground surface where TGround is evaluated (buried pipes ~1-2 m)";
      parameter SI.ThermalDiffusivity alphaSoil = 0.5e-6 "Soil thermal diffusivity (dry sand ~0.3e-6, moist clay/loam ~0.5e-6, wet rock ~1e-6 m2/s)";
      parameter SI.TemperatureDifference dTGroundMean = 0 "Offset of the mean ground temperature with respect to TMean (e.g. snow cover, shading)";
      parameter SI.Time tWarmestDay = 15*3600 "Time of day of the warmest surface temperature";
      // Damped-wave solution of the 1-D heat equation in a semi-infinite soil:
      //   amplitude(z) = A*exp(-z/d_p),  phase lag(z) = z/d_p,
      //   damping depth d_p = sqrt(alpha*P/pi)   (P = period of the wave)
      final parameter SI.Length dampingDepthAnnual = sqrt(alphaSoil*year/pi) "Damping depth of the annual wave (about 2.2 m for alpha = 0.5e-6)";
      final parameter SI.Length dampingDepthDaily = sqrt(alphaSoil*day/pi) "Damping depth of the daily wave (about 0.12 m for alpha = 0.5e-6)";
      final parameter Real DampingAnnualCoeff(unit = "1/m") = 1/dampingDepthAnnual "Attenuation coefficient k of the annual wave: exp(-k*depth)";
      final parameter Real DampingDailyCoeff(unit = "1/m") = 1/dampingDepthDaily "Attenuation coefficient of the daily wave";
      final parameter Real PhaseShiftAnnualCoeff(unit = "rad/m") = 1/dampingDepthAnnual "Phase lag per metre of the annual wave";
      final parameter Real PhaseShiftDailyCoeff(unit = "rad/m") = 1/dampingDepthDaily "Phase lag per metre of the daily wave";
      // ------------------------------------------------------------------- Solar
      parameter Real GPeak(unit = "W/m2") = 1000 "Peak solar irradiance at solar noon (used only if seasonalSolar = false)";
      parameter Boolean seasonalSolar = true "true: noon peak follows the seasonal daily irradiation H(t) below";
      parameter Real HMean(unit = "kWh/(m2.d)") = 3.48 "Annual mean daily irradiation (Poulsbo, PVWatts, Task 2 Fig. 3)";
      parameter Real HAmplitude(unit = "kWh/(m2.d)") = 2.8 "Seasonal swing of the daily irradiation (Jul 6.47, Dec 0.90)";
      parameter SI.Time tSunniest = 190*86400 "Time of the sunniest day";
      parameter SI.Time tSunrise = 6*3600 "Sunrise (half-sine model)";
      parameter SI.Time tSunset = 18*3600 "Sunset (half-sine model)";
      // -------------------------------------------------------------------- Wind
      parameter SI.Velocity vWindMean = 3 "Annual mean wind speed";
      parameter SI.Velocity vWindAmplitude = 1.5 "Seasonal wind-speed swing";
      parameter SI.Time tWindiest = 30*86400 "Time of the windiest day";
      parameter SI.Velocity vWindMin = 0.5 "Lower clip of the wind speed";
      // -------------------------------------------------------------- Parameters
      parameter SI.Time year = 365*86400 "Length of the simulated year";
      parameter SI.Time day = 86400 "Length of one day";
      // ---------------------------------------------------------------- Connectors
      Modelica.Blocks.Interfaces.RealOutput TOutdoor(final quantity = "ThermodynamicTemperature", final unit = "K", displayUnit = "degC") "Outdoor dry-bulb temperature" annotation(
        Placement(transformation(extent = {{100, 40}, {120, 60}})));
      Modelica.Blocks.Interfaces.RealOutput solarGain(final unit = "W/m2") "Global horizontal irradiance" annotation(
        Placement(transformation(extent = {{100, -10}, {120, 10}})));
      Modelica.Blocks.Interfaces.RealOutput windSpeed(final unit = "m/s") "Wind speed at 10 m (used by the envelope convection coefficient)" annotation(
        Placement(transformation(extent = {{100, -60}, {120, -40}})));
      Modelica.Blocks.Interfaces.RealOutput TGround(final quantity = "ThermodynamicTemperature", final unit = "K", displayUnit = "degC") "Undisturbed ground temperature at the given depth" annotation(
        Placement(transformation(extent = {{100, -110}, {120, -90}})));
      // ---------------------------------------------------------------- Variables
      Real H(unit = "kWh/(m2.d)") "Daily global horizontal irradiation";
      Real GPeakDay(unit = "W/m2") "Noon peak of the half-sine on the current day";
      SI.Temperature TSurface "Ground surface temperature (= outdoor air, no snow/solar offset)";
    equation
// Seasonal cosine plus a daily cosine (warmest time 15:00).
      TOutdoor = TMean + TSeasonAmplitude*cos(2*pi*(time - tWarmest)/year) + TDailyAmplitude*cos(2*pi*(time - tWarmestDay)/day);
// Ground temperature at depth z: each wave is attenuated by exp(-z/d_p) and
// delayed by z/d_p radians. The phase is referred to the same warmest times as
// the outdoor air, so the ground is warmest in autumn (lag of ~40 days at 1.5 m).
      TSurface = TOutdoor;
      TGround = TMean + dTGroundMean + TSeasonAmplitude*exp(-DampingAnnualCoeff*depth)*cos(2*pi*(time - tWarmest)/year - PhaseShiftAnnualCoeff*depth) + TDailyAmplitude*exp(-DampingDailyCoeff*depth)*cos(2*pi*(time - tWarmestDay)/day - PhaseShiftDailyCoeff*depth);
// Solar radiation as a half-wave sinusoid: sunrise 06:00, noon peak, sunset 18:00.
// max() clips the night-time negative half-cycle.
// Half-sine over 12 h integrates to GPeakDay*12h*2/pi, so GPeakDay = pi/24*H*1000.
      H = HMean + HAmplitude*cos(2*pi*(time - tSunniest)/year);
      GPeakDay = if seasonalSolar then pi/24*1000*H else GPeak;
      solarGain = GPeakDay*max(0, sin(pi*(time - tSunrise)/(tSunset - tSunrise)));
// Slow seasonal wind variation, always positive.
      windSpeed = max(vWindMin, vWindMean + vWindAmplitude*cos(2*pi*(time - tWindiest)/year));
      annotation(
        experiment(StartTime = 0, StopTime = 604800, Interval = 600, Tolerance = 1e-6),
        Icon(graphics = {Ellipse(extent = {{-70, 70}, {70, -70}}, lineColor = {220, 140, 0}, fillColor = {255, 220, 80}, fillPattern = FillPattern.Solid), Line(points = {{0, 100}, {0, 76}}, color = {220, 140, 0}, thickness = 2), Line(points = {{0, -76}, {0, -100}}, color = {220, 140, 0}, thickness = 2), Line(points = {{76, 0}, {100, 0}}, color = {220, 140, 0}, thickness = 2), Line(points = {{-76, 0}, {-100, 0}}, color = {220, 140, 0}, thickness = 2), Text(extent = {{-100, -82}, {100, -110}}, textString = "Weather")}),
        Documentation(info = "<html>
    <p>Simple <b>periodic</b> weather boundary model. It is not a weather file: it
    reproduces the annual and daily cycles of the Poulsbo (WA) climate that were
    used in Task 2, plus the temperature of the ground at the depth of the buried
    pipes.</p>
    
    <h4>Outdoor temperature</h4>
    <p><code>T = TMean + TSeasonAmplitude*cos(2*pi*(t-tWarmest)/year)
     + TDailyAmplitude*cos(2*pi*(t-15h)/day)</code></p>
    <p>Default values give about 4.5 &deg;C in January and 19 &deg;C in August,
    which matches Fig. 1 of Task 2.</p>
    
    <h4>Ground temperature profile</h4>
    <p>Solution of the 1-D heat equation in a semi-infinite soil driven by a
    sinusoidal surface temperature. For a wave of period <code>P</code> the damping
    depth is <code>d = sqrt(alpha*P/pi)</code> and at depth <code>z</code>:</p>
    <p><code>T(z,t) = TMean + A*exp(-z/d)*cos(2*pi*(t-tWarmest)/P - z/d)</code></p>
    <p>The annual and the daily wave are added. With <code>alphaSoil = 0.5e-6</code>
    m&sup2;/s: <code>d_annual = 2.2 m</code>, <code>d_daily = 0.12 m</code>. At
    <code>depth = 1.5 m</code> the annual swing is reduced to about 51 % (3.7 K) and
    delayed by about 40 days; the daily wave practically disappears. The damping and
    phase coefficients are <b>derived</b> from <code>alphaSoil</code>, so only
    <code>depth</code> and <code>alphaSoil</code> need to be set.</p>
    <p><code>TGround</code> is meant for the <code>ambient</code> port of the
    <code>Pipe</code> blocks (through a <code>PrescribedTemperature</code>).</p>
    
    <h4>Solar irradiance</h4>
    <p>A half sine wave between 06:00 and 18:00 solar time. Its amplitude is chosen
    so that the daily energy matches the monthly mean daily irradiation of
    PVWatts (Fig. 3 of Task 2): <code>GPeak = pi/24 * H</code> with
    <code>H</code> in kWh/(m&sup2;&middot;d). Only the <b>global horizontal</b>
    irradiance is provided; <code>BuildingLoads</code> splits it into beam and
    diffuse with the Erbs correlation and projects it on every facade.</p>
    
    <h4>Wind</h4>
    <p>The course notes suggest including wind speed to improve the calculation of
    the envelope losses. <code>BuildingLoads</code> uses it in
    <code>h = 2.8 + 3*Vwind</code> (Eq. 3 of Task 2).</p>
    
    <h4>Assumptions and limitations</h4>
    <ul>
    <li>No cloud transients: every day has the same shape, only the amplitude
        changes with the season. Real irradiance has much more variance.</li>
    <li>No humidity and no rain. The Task 2 model does include a latent load, but
        it is controlled by constant humidity ratios.</li>
    <li>Solar time = simulation time (no equation of time, no longitude
        correction).</li>
    <li>Homogeneous soil, constant diffusivity, no snow cover, no moisture
        movement, and the surface temperature equals the air temperature.</li>
    </ul>
    </html>"));
    end WeatherProfile;

    model InternalGains "Occupants, lighting and equipment gains with the weekly schedule of Task 2"
      import SI = Modelica.Units.SI;
      // ------------------------------------------------------------ Occupants
      parameter Integer nPersons = 4 "People living in the house";
      parameter SI.HeatFlowRate QPersonMale = 130 "Sedentary adult male";
      parameter SI.HeatFlowRate QPersonFemale = 115 "Sedentary adult female";
      final parameter SI.HeatFlowRate QAllPersons = QPersonMale + (nPersons - 1)*QPersonFemale "All occupants at home";
      parameter SI.HeatFlowRate QFewerPersons = 360 "3 occupants (weekend 13-15 h, Task 2 Table 8)";
      // ------------------------------------------------------------- Lighting
      parameter SI.HeatFlowRate QLighting = 389.74 "Lighting when on: 4.95 W/m2 * 78.73 m2 of illuminated rooms, Eq. (9)";
      // ------------------------------------------------------------ Equipment
      // CHANGED 2026-12-18: QFridge 669.6 W -> 75 W. 669.6 W is close to the
      // rated (compressor) power, but a fridge cycles: its mean consumption is
      // ~50-100 W (~400-900 kWh/year). With 669.6 W always on, each house got
      // ~5.9 MWh/year of extra internal heat and the yearly cooling demand of the
      // village came out larger than the heating demand.
      parameter SI.HeatFlowRate QFridge = 75 "Refrigerator, mean power over its on/off cycles, always on (was 669.6 W)";
      parameter SI.HeatFlowRate QComputers = 270 "Master-bedroom computers, on when somebody is at home";
      parameter SI.HeatFlowRate QStove = 2200 "Stove, only during the cooking hour";
      // ------------------------------------------------------------- Schedule
      parameter Integer dayOffset = 0 "0 = time 0 is a Monday; 1 = time 0 is a Sunday ... (affects the week-end pattern)";
      // ------------------------------------------------------------ Connectors
      Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPort "Indoor air node" annotation(
        Placement(transformation(extent = {{90, -10}, {110, 10}})));
      Modelica.Blocks.Interfaces.RealOutput QOccupants(unit = "W") "Gain from the occupants" annotation(
        Placement(transformation(extent = {{100, 50}, {120, 70}})));
      Modelica.Blocks.Interfaces.RealOutput QLightingOut(unit = "W") "Gain from lighting" annotation(
        Placement(transformation(extent = {{100, 10}, {120, 30}})));
      Modelica.Blocks.Interfaces.RealOutput QEquipmentOut(unit = "W") "Gain from equipment" annotation(
        Placement(transformation(extent = {{100, -30}, {120, -10}})));
      Modelica.Blocks.Interfaces.RealOutput QTotal(unit = "W") "Total internal gain delivered to the indoor air" annotation(
        Placement(transformation(extent = {{100, -70}, {120, -50}})));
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
      peopleHome = if weekend then (hourOfDay < 18 or hourOfDay >= 20) else (hourOfDay < 7 or hourOfDay >= 17);
      reducedOccupancy = weekend and hourOfDay >= 13 and hourOfDay < 15;
//      Week:     lights 06-07 and 17-24 | Week-end: lights 11-18 and 20-24
      lightsOn = if weekend then ((hourOfDay >= 11 and hourOfDay < 18) or hourOfDay >= 20) else (hourOfDay >= 17 or (hourOfDay >= 6 and hourOfDay < 7));
//      Week:     cooking 19-20 | Week-end: cooking 11-12
      stoveOn = if weekend then (hourOfDay >= 11 and hourOfDay < 12) else (hourOfDay >= 19 and hourOfDay < 20);
// ---- Gains
      QOccupants = if peopleHome then (if reducedOccupancy then QFewerPersons else QAllPersons) else 0;
      QLightingOut = if lightsOn then QLighting else 0;
      QEquipmentOut = QFridge + (if peopleHome then QComputers else 0) + (if stoveOn then QStove else 0);
      QTotal = QOccupants + QLightingOut + QEquipmentOut;
// heatPort.Q_flow > 0 means "heat goes into this block"; the gains go into
// the air, i.e. they leave this block, so Q_flow is negative.
      heatPort.Q_flow = -QTotal;
      annotation(
        Icon(graphics = {Rectangle(extent = {{-80, 80}, {80, -80}}, lineColor = {0, 120, 0}, fillColor = {235, 255, 235}, fillPattern = FillPattern.Solid), Ellipse(extent = {{-20, 40}, {20, 0}}, lineColor = {0, 120, 0}, fillColor = {255, 255, 255}, fillPattern = FillPattern.Solid), Line(points = {{0, 20}, {0, -20}}, color = {0, 120, 0}, thickness = 2), Line(points = {{-30, -20}, {30, -20}}, color = {0, 120, 0}, thickness = 2), Line(points = {{-30, -40}, {30, -40}}, color = {0, 120, 0}, thickness = 2), Text(extent = {{-80, -50}, {80, -72}}, textString = "Gains")}),
        Documentation(info = "<html>
    <p>Internal gains of the house, with the occupancy patterns of Task 2
    (Tables 2 and 3) and the ASHRAE values used in the report:</p>
    <table border=\"1\" cellspacing=\"0\" cellpadding=\"2\">
    <tr><th>Term</th><th>Value</th><th>When</th></tr>
    <tr><td>Occupants</td><td>475 W (130 + 3x115)</td>
        <td>week 00-07 &amp; 17-24, week-end 00-18 &amp; 20-24</td></tr>
    <tr><td>Occupants</td><td>360 W (3 people)</td><td>week-end 13-15</td></tr>
    <tr><td>Lighting</td><td>389.74 W</td><td>week 06-07 &amp; 17-24, week-end 11-18 &amp; 20-24</td></tr>
    <tr><td>Refrigerator</td><td>75 W (mean; was 669.6 W)</td><td>always</td></tr>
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

    model BuildingLoads "Envelope losses, solar gains and infiltration/ventilation of the Poulsbo house (Task 2)"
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
      parameter Real beta[n](each unit = "rad") = {0.546302, 0.546302, 0.786843, 0.786843, 0.786843, 0.786843, 0.546302, 0.546302, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57, 1.57} "Tilt";
      parameter Real gamma[n](each unit = "rad") = {-1.57, 1.57, 3.14, 0, 3.14, 0, 3.14, 0, 3.14, 3.14, -1.57, -1.57, 0, 0, 1.57, 1.57, 2.355, 2.355, 0.785, 0.785} "Azimuth";
      parameter SI.Area A[n] = {49.80841, 66.1516, 2.433747, 2.433747, 10.81665, 10.81665, 6.296999, 6.296999, 32.52375, 39.06, 17.26875, 38.83915, 15.255, 36.45, 19.10971, 14.91908, 5.77002, 5.449395, 8.47002, 5.449395};
      parameter SI.Area AWin[n] = {0, 0, 0, 0, 0, 0, 0, 0, 3.42, 1.44, 2.7, 6.48, 0.72, 4.05, 5.04, 2.7, 5.4, 2.7, 2.7, 2.7};
      // Binary beam shading (Task 2): beam blocked when the sun is within +-45 deg
      // of the obstruction's azimuth and lower than this elevation. 0 = no obstruction.
      parameter Real shadeSouth[n](each unit = "deg") = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 74.38459, 62.06839, 62.06839, 62.06839, 62.06839, 62.06839, 62.06839, 62.06839} "Neighbouring house to the south";
      parameter Real shadeWest[n](each unit = "deg") = {38.46447, 25.96337, 38.46447, 38.46447, 38.46447, 38.46447, 41.86037, 41.86037, 55.70455, 55.70455, 55.70455, 55.70455, 55.70455, 55.70455, 63.80489, 55.70455, 68.5755, 61.45083, 68.5755, 61.45083} "Trees to the west";
      final parameter SI.CoefficientOfHeatTransfer UOpaque[n] = cat(1, fill(URoof, nRoof), fill(UWall, n - nRoof));
      final parameter Real alphaOpaque[n] = cat(1, fill(alphaRoof, nRoof), fill(alphaWall, n - nRoof));
      // ---------------------------------- Buffer spaces (garage, crawlspace)
      parameter SI.Area AGarageWall = 36.3375 "Table 5";
      parameter SI.Area AGarageCeiling = 3.6 "Table 5";
      parameter SI.Area AFloor = 115 "Ground-floor conditioned area (~half of 230 m2, assumed)";
      parameter SI.TemperatureDifference dTBuffer = 5 "Unconditioned buffer at T_out + 5 K in winter (ACCA Manual J, Task 2)";
      // ------------------------------------- Infiltration and ventilation
      parameter SI.Volume V = 230*2.5 "Conditioned volume: 2476 ft2 = 230 m2 x 2.5 m (assumed)";
      parameter Real ACH(unit = "1/h") = 0.3 "Infiltration (Task 2)";
      parameter SI.VolumeFlowRate VVent = 0.0294 "Whole-house ventilation: 0.01*2476 + 7.5*(4+1) = 62 cfm (WA code)";
      parameter Real etaHR = 0 "Heat-recovery efficiency of ventilation (0 = none)";
      parameter SI.Density rhoAir = 1.2;
      parameter SI.SpecificHeatCapacity cpAir = 1005;
      parameter Boolean includeLatent = false "Add latent load (only meaningful if indoor air is humidified)";
      parameter Real wOut = 0.0040 "Outdoor humidity ratio, kg/kg (winter, ~88% RH at 4 C)";
      parameter Real wIn = 0.0083 "Indoor humidity ratio, kg/kg (22 C, 50% RH)";
      parameter SI.SpecificEnthalpy hfg = 2.5e6;
      // -------------------------------------------- Beam/diffuse split limits
      parameter Real kTMax = 0.8 "Upper limit of clearness index (Erbs validity)";
      parameter SI.Irradiance DNIMax = 1000 "Cap on derived direct normal irradiance";
      parameter Real alphaMinBeam(unit = "deg") = 10 "Below this sun elevation all radiation is diffuse";
      // ------------------------------------------------------- Connectors
      Modelica.Blocks.Interfaces.RealInput TOut(unit = "K", displayUnit = "degC") "Outdoor dry-bulb temperature (WeatherProfile.TOutdoor)" annotation(
        Placement(transformation(extent = {{-140, 20}, {-100, 60}})));
      Modelica.Blocks.Interfaces.RealInput GHI(unit = "W/m2") "Global horizontal irradiance (WeatherProfile.solarGain)" annotation(
        Placement(transformation(extent = {{-140, -60}, {-100, -20}})));
      Modelica.Blocks.Interfaces.RealInput windSpeed(unit = "m/s") "Wind speed (WeatherProfile.windSpeed), used in h = 2.8 + 3*V" annotation(
        Placement(transformation(extent = {{-140, -110}, {-100, -70}})));
      Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPort "Indoor air node (connect to the air capacity / radiator)" annotation(
        Placement(transformation(extent = {{90, -10}, {110, 10}})));
      Modelica.Blocks.Interfaces.RealOutput QNet(unit = "W") "Net gain to the indoor air (>0 gain, <0 loss)" annotation(
        Placement(transformation(extent = {{100, -70}, {120, -50}})));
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
      final parameter Real UA(unit = "W/K") = sum(UOpaque[i]*(A[i] - AWin[i]) + UWin*AWin[i] for i in 1:n) + UFloor*(AFloor + AGarageCeiling) + UWall*AGarageWall + rhoAir*cpAir*(ACH*V/3600 + VVent*(1 - etaHR)) "Overall loss coefficient";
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
      gammaSun = noEvent(sign(sin(omega)))*acos(max(-1, min(1, (cosThetaZ*sin(phi) - sin(delta))/(sqrt(max(1e-6, 1 - cosThetaZ^2))*cos(phi)))));
      sunUp = noEvent(alphaSun > alphaMinBeam*D2R);
// ---- Split GHI into beam and diffuse (Erbs correlation)
      G0h = Gsc*(1 + 0.033*cos(2*pi*nDay/365))*max(0, cosThetaZ);
      kT = noEvent(if sunUp and G0h > 1 then min(GHI/G0h, kTMax) else 0);
      kd = noEvent(if kT <= 0.22 then 1 - 0.09*kT elseif kT <= 0.80 then 0.9511 - 0.1604*kT + 4.388*kT^2 - 16.638*kT^3 + 12.336*kT^4 else 0.165);
      GDif = noEvent(if sunUp then kd*GHI else GHI);
      DNI = noEvent(if sunUp then min((GHI - GDif)/cosThetaZ, DNIMax) else 0);
// ---- Per surface
      for i in 1:n loop
        cosTheta[i] = sin(delta)*sin(phi)*cos(beta[i]) - sin(delta)*cos(phi)*sin(beta[i])*cos(gamma[i]) + cos(delta)*cos(phi)*cos(beta[i])*cos(omega) + cos(delta)*sin(phi)*sin(beta[i])*cos(gamma[i])*cos(omega) + cos(delta)*sin(beta[i])*sin(gamma[i])*sin(omega);
        SF[i] = noEvent(if (abs(gammaSun) <= pi/4 and alphaSun < shadeSouth[i]*D2R) or (abs(gammaSun - pi/2) <= pi/4 and alphaSun < shadeWest[i]*D2R) then 0 else 1);
        It[i] = DNI*SF[i]*noEvent(max(0, cosTheta[i])) + GDif*(1 + cos(beta[i]))/2 + GHI*rhoGround*(1 - cos(beta[i]))/2;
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
      QInf = rhoAir*ACH*V/3600*(cpAir*(TOut - TIn) + (if includeLatent then hfg*(wOut - wIn) else 0));
      QVent = rhoAir*VVent*((1 - etaHR)*cpAir*(TOut - TIn) + (if includeLatent then hfg*(wOut - wIn) else 0));
// ---- Balance
      QTransmission = QRoofs + QWalls + QWindowsCond + QFloor + QGarage;
      QNet = QTransmission + QSolarWindows + QInf + QVent;
      heatPort.Q_flow = -QNet;
      QHeatDemand = max(0, -QNet);
      QCoolDemand = max(0, QNet);
      annotation(
        Icon(graphics = {Polygon(points = {{-80, -80}, {-80, 20}, {0, 80}, {80, 20}, {80, -80}, {-80, -80}}, lineColor = {120, 60, 20}, fillColor = {250, 235, 210}, fillPattern = FillPattern.Solid), Rectangle(extent = {{-50, -10}, {-15, -45}}, lineColor = {0, 0, 180}, fillColor = {180, 220, 255}, fillPattern = FillPattern.Solid), Rectangle(extent = {{15, -10}, {50, -45}}, lineColor = {0, 0, 180}, fillColor = {180, 220, 255}, fillPattern = FillPattern.Solid), Text(extent = {{-100, -85}, {100, -110}}, textString = "Loads")}),
        Documentation(info = "<html>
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

    model Radiator "Water-to-air emitter that delivers the heat of the secondary loop to the room"
      import SI = Modelica.Units.SI;
      parameter SI.ThermalConductance UA = 200 "UA of the emitter (all radiators / floor heating of the house)";
      parameter SI.MassFlowRate m_flow = 0.1 "Water flow rate of the house circuit";
      parameter SI.SpecificHeatCapacity cp = 4186 "Specific heat capacity of water";
      final parameter SI.ThermalConductance C = max(m_flow, 1e-4)*cp "Capacity rate of the water stream, W/K";
      // Q = UA*(T_mean - T_air) with T_mean = T_return + Q/(2*C)  =>
      // Q = UA*(T_return - T_air) / (1 - UA/(2*C)).  The factor cannot be <= 0.
      final parameter Real flowFactor = max(0.15, 1 - UA/(2*C)) "Correction that accounts for the water temperature drop inside the emitter";
      // ------------------------------------------------------------ Connectors
      Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a fluid "Secondary loop water (the node temperature is the return temperature)" annotation(
        Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
      Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a air "Indoor air" annotation(
        Placement(transformation(extent = {{90, -10}, {110, 10}})));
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
        Icon(graphics = {Rectangle(extent = {{-60, 60}, {60, -60}}, lineColor = {120, 60, 20}, fillColor = {230, 230, 230}, fillPattern = FillPattern.Solid), Line(points = {{-45, 50}, {-45, -50}}, color = {200, 60, 60}, thickness = 2), Line(points = {{-27, 50}, {-27, -50}}, color = {200, 60, 60}, thickness = 2), Line(points = {{-9, 50}, {-9, -50}}, color = {200, 60, 60}, thickness = 2), Line(points = {{9, 50}, {9, -50}}, color = {200, 60, 60}, thickness = 2), Line(points = {{27, 50}, {27, -50}}, color = {200, 60, 60}, thickness = 2), Line(points = {{45, 50}, {45, -50}}, color = {200, 60, 60}, thickness = 2), Text(extent = {{-90, -62}, {90, -88}}, textString = "Radiator")}),
        Documentation(info = "<html>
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

    block Thermostat "On/off room thermostat with hysteresis; its output commands the heat exchanger"
      import SI = Modelica.Units.SI;
      parameter SI.Temperature TSet = 295.15 "Desired indoor temperature (22 degC)";
      parameter SI.TemperatureDifference band = 1 "Total hysteresis band, K (switching at TSet +- band/2)";
      Modelica.Blocks.Interfaces.RealInput TIn(final unit = "K", displayUnit = "degC") "Indoor air temperature" annotation(
        Placement(transformation(extent = {{-140, -20}, {-100, 20}})));
      Modelica.Blocks.Interfaces.BooleanOutput heatRequest "true = the house needs heat" annotation(
        Placement(transformation(extent = {{100, -10}, {120, 10}})));
      Modelica.Blocks.Logical.Hysteresis hysteresis(final uLow = TSet - band/2, final uHigh = TSet + band/2) annotation(
        Placement(transformation(extent = {{-40, -10}, {-20, 10}})));
    equation
      connect(TIn, hysteresis.u);
// The hysteresis block is "true" when the room is too warm, so the heat
// request is its negation.
      heatRequest = not hysteresis.y;
      annotation(
        Icon(graphics = {Rectangle(extent = {{-80, 60}, {80, -60}}, lineColor = {0, 0, 180}, fillColor = {235, 235, 255}, fillPattern = FillPattern.Solid), Text(extent = {{-60, 20}, {60, -20}}, textString = "TSet"), Text(extent = {{-90, -64}, {90, -90}}, textString = "Thermostat")}),
        Documentation(info = "<html>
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

    model Building "The house: envelope, internal gains, thermal mass, emitter and thermostat"
      import SI = Modelica.Units.SI;
      // ------------------------------------------------------------- Set points
      parameter SI.Temperature TSet = 295.15 "Desired indoor temperature";
      parameter SI.TemperatureDifference thermostatBand = 1 "Thermostat hysteresis band";
      // ---------------------------------------------------------- Thermal mass
      parameter SI.HeatCapacity CAir = 6.9e5 "Air of the house: 575 m3 x 1.2 kg/m3 x 1005 J/(kg.K)";
      parameter SI.HeatCapacity CFurniture = 2.5e6 "Furniture, partitions and internal structure (light-frame house)";
      parameter SI.Temperature TStart = 295.15 "Initial indoor temperature";
      // --------------------------------------------------------------- Emitter
      parameter SI.ThermalConductance UAradiator = 200 "UA of the emitters";
      parameter SI.MassFlowRate mSecondary = 0.1 "Water flow of the house circuit";
      parameter SI.SpecificHeatCapacity cpWater = 4186;
      // ---------------------------------------------------------------- Cooling
      parameter SI.HeatFlowRate QCoolMax = 10e3 "Cooling capacity available in the house (0 = no cooling at all)";
      parameter SI.ThermalConductance KCool = 20e3 "Gain of the ideal cooling controller";
      // ------------------------------------------------------------ Connectors
      Modelica.Blocks.Interfaces.RealInput TOut(unit = "K", displayUnit = "degC") "Outdoor temperature" annotation(
        Placement(transformation(extent = {{-160, 50}, {-120, 90}})));
      Modelica.Blocks.Interfaces.RealInput GHI(unit = "W/m2") "Global horizontal irradiance" annotation(
        Placement(transformation(extent = {{-160, -10}, {-120, 30}})));
      Modelica.Blocks.Interfaces.RealInput windSpeed(unit = "m/s") "Wind speed" annotation(
        Placement(transformation(extent = {{-160, -70}, {-120, -30}})));
      Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a fluid "Secondary loop water (its temperature is the loop return temperature)" annotation(
        Placement(transformation(extent = {{120, -10}, {140, 10}})));
      Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a air "Indoor air node, exposed for extra gains or an ideal heater in the tests" annotation(
        Placement(transformation(extent = {{120, 30}, {140, 50}})));
      Modelica.Blocks.Interfaces.BooleanOutput heatRequest "true = the house asks for heat" annotation(
        Placement(transformation(extent = {{100, -90}, {120, -70}})));
      // --------------------------------------------------------------- Outputs
      Modelica.Blocks.Interfaces.RealOutput TIn(unit = "K", displayUnit = "degC") "Indoor air temperature" annotation(
        Placement(transformation(extent = {{100, 60}, {120, 80}})));
      Modelica.Blocks.Interfaces.RealOutput QHeatDemand(unit = "W") "Instantaneous heating demand of the envelope" annotation(
        Placement(transformation(extent = {{100, 20}, {120, 40}})));
      Modelica.Blocks.Interfaces.RealOutput QCoolDemand(unit = "W") "Instantaneous cooling demand of the envelope" annotation(
        Placement(transformation(extent = {{100, -40}, {120, -20}})));
      Modelica.Blocks.Interfaces.RealOutput QCoolDelivered(unit = "W") "Cooling actually removed from the air by the ideal cooler" annotation(
        Placement(transformation(extent = {{100, -120}, {120, -100}})));
      // ------------------------------------------------------------- Sub-models
      BuildingLoads envelope annotation(
        Placement(transformation(extent = {{-70, 30}, {-30, 70}})));
      InternalGains gains annotation(
        Placement(transformation(extent = {{-70, -50}, {-30, -10}})));
      Radiator radiator(final UA = UAradiator, final m_flow = mSecondary, final cp = cpWater) annotation(
        Placement(transformation(extent = {{70, -50}, {30, -10}})));
      Thermostat thermostat(final TSet = TSet, final band = thermostatBand) annotation(
        Placement(transformation(extent = {{30, -90}, {70, -70}})));
      Modelica.Thermal.HeatTransfer.Components.HeatCapacitor airMass(final C = CAir + CFurniture, final T(start = TStart, fixed = true)) "Indoor air plus furniture" annotation(
        Placement(transformation(extent = {{-10, -20}, {10, 0}})));
      // Ideal cooler: represents the cooling that the district cooling network
      // (or a local chiller) must supply. It is a boundary condition, not a model
      // of the cooling equipment.
      Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow idealCooler annotation(
        Placement(transformation(extent = {{-70, -90}, {-50, -70}})));
      Modelica.Blocks.Sources.RealExpression coolCommand(y = -QCoolDelivered) annotation(
        Placement(transformation(extent = {{-110, -90}, {-90, -70}})));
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
      connect(envelope.heatPort, airMass.port) annotation(
        Line(points = {{-30, 50}, {-20, 50}, {-20, -30}, {0, -30}, {0, -20}}, color = {191, 0, 0}));
      connect(gains.heatPort, airMass.port) annotation(
        Line(points = {{-30, -30}, {0, -30}, {0, -20}}, color = {191, 0, 0}));
      connect(radiator.air, airMass.port) annotation(
        Line(points = {{30, -30}, {0, -30}, {0, -20}}, color = {191, 0, 0}));
      connect(air, airMass.port) annotation(
        Line(points = {{130, 40}, {10, 40}, {10, -30}, {0, -30}, {0, -20}}, color = {191, 0, 0}));
      connect(coolCommand.y, idealCooler.Q_flow) annotation(
        Line(points = {{-89, -80}, {-70, -80}}, color = {0, 0, 127}));
      connect(idealCooler.port, airMass.port) annotation(
        Line(points = {{-50, -80}, {-20, -80}, {-20, -30}, {0, -30}, {0, -20}}, color = {191, 0, 0}));
// --- Weather boundary conditions.
      connect(TOut, envelope.TOut) annotation(
        Line(points = {{-140, 70}, {-80, 70}, {-80, 58}, {-70, 58}}, color = {0, 0, 127}));
      connect(GHI, envelope.GHI) annotation(
        Line(points = {{-140, 10}, {-90, 10}, {-90, 42}, {-70, 42}}, color = {0, 0, 127}));
      connect(windSpeed, envelope.windSpeed) annotation(
        Line(points = {{-140, -50}, {-85, -50}, {-85, 32}, {-70, 32}}, color = {0, 0, 127}));
// --- Water side: this port is the radiator connection to the secondary loop.
      connect(fluid, radiator.fluid) annotation(
        Line(points = {{130, 0}, {115, 0}, {115, -20}, {138, -20}, {138, -30}, {70, -30}}, color = {191, 0, 0}));
// --- Control: thermostat watches the room, commands the heat exchanger.
      connect(TIn, thermostat.TIn) annotation(
        Line(points = {{110, 70}, {90, 70}, {90, -60}, {20, -60}, {20, -80}, {30, -80}}, color = {0, 0, 127}));
      connect(thermostat.heatRequest, heatRequest) annotation(
        Line(points = {{72, -80}, {110, -80}}, color = {255, 0, 255}));
      annotation(
        Icon(graphics = {Polygon(points = {{-70, -60}, {-70, 30}, {0, 80}, {70, 30}, {70, -60}, {-70, -60}}, lineColor = {120, 60, 20}, fillColor = {250, 235, 210}, fillPattern = FillPattern.Solid), Rectangle(extent = {{-40, 0}, {-10, -35}}, lineColor = {0, 0, 180}, fillColor = {180, 220, 255}, fillPattern = FillPattern.Solid), Rectangle(extent = {{10, 0}, {40, -35}}, lineColor = {0, 0, 180}, fillColor = {180, 220, 255}, fillPattern = FillPattern.Solid), Text(extent = {{-80, -64}, {80, -90}}, textString = "Building")}),
        Documentation(info = "<html>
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
    annotation(
      Icon(graphics = {Polygon(points = {{-80, -80}, {-80, 20}, {0, 80}, {80, 20}, {80, -80}, {-80, -80}}, lineColor = {120, 60, 20}, fillColor = {250, 235, 210}, fillPattern = FillPattern.Solid), Rectangle(extent = {{-50, -10}, {-15, -45}}, lineColor = {0, 0, 180}, fillColor = {180, 220, 255}, fillPattern = FillPattern.Solid), Rectangle(extent = {{15, -10}, {50, -45}}, lineColor = {0, 0, 180}, fillColor = {180, 220, 255}, fillPattern = FillPattern.Solid), Text(extent = {{-100, -85}, {100, -110}}, textString = "Demand")}),
      Documentation(info = "<html>
  <p>Everything that happens on the <b>secondary</b> (building) side of the heat
  exchanger:</p>
  <ul>
  <li><code>WeatherProfile</code>: outdoor temperature, global horizontal
      irradiance and wind speed (boundary conditions).</li>
  <li><code>BuildingLoads</code>: envelope, solar gains and
      infiltration/ventilation of the Poulsbo house (Task 2). Gives one net
      heat flow to the indoor air node.</li>
  <li><code>InternalGains</code>: occupants, lighting and equipment with the
      weekly schedule of Task 2 (Tables 2 and 3).</li>
  <li><code>Radiator</code>: water-to-air emitter that transfers the heat of the
      secondary loop to the indoor air.</li>
  <li><code>Thermostat</code>: on/off room thermostat with hysteresis. Its
      Boolean output is the <code>heatRequest</code> that travels to the heat
      exchanger.</li>
  <li><code>Building</code>: assembles all of the above around one indoor air
      node (one <code>HeatCapacitor</code>) and exposes a single water HeatPort to
      the secondary network.</li>
  </ul>
  </html>"));
  end Demand;

  package HeatExchanger
    "Heat exchanger between the district (primary) network and the house (secondary) network"
      model HeatExchanger "Counterflow water-to-water heat exchanger, epsilon-NTU, with on/off control"
        import SI = Modelica.Units.SI;
        // ------------------------------------------------------------- Geometry
        parameter SI.ThermalConductance UA = 250 "Overall conductance UA of the exchanger, W/K";
        parameter SI.MassFlowRate m_flowSecondary = 0.1 "Secondary (house) water flow";
        parameter SI.SpecificHeatCapacity cpPrimary = 4186 "Water";
        parameter SI.SpecificHeatCapacity cpSecondary = 4186 "Water";
        // ------------------------------------------------ Derived (final) values
        final parameter SI.ThermalConductance C2 = max(m_flowSecondary, 1e-4)*cpSecondary "Capacity rate of the secondary stream";
        // ------------------------------------------------------ Primary flow input
        Modelica.Blocks.Interfaces.RealInput m_flowPrimary(unit = "kg/s") "Primary (district) mass flow rate, from the pump" annotation(
          Placement(transformation(origin = {-60, 110}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
        // ---------------------------- Values that now change with the primary flow
        SI.ThermalConductance C1 "Capacity rate of the primary stream";
        SI.ThermalConductance Cmin;
        SI.ThermalConductance Cmax;
        Real Cr "Capacity ratio";
        Real NTU "Number of transfer units";
        Real epsilon "Effectiveness of the counterflow exchanger";
        // ------------------------------------------------------------ Connectors
        Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a primary_in "Primary inlet: from pipe.port_out (reads T)" annotation(
          Placement(transformation(extent = {{-110, 30}, {-90, 50}})));
        Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b primary_out "Primary outlet: to pipe.port_in (sets T = TPrimaryReturn)" annotation(
          Placement(transformation(extent = {{90, 30}, {110, 50}})));
        Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a secondary "Secondary network at the heat exchanger inlet (house return)" annotation(
          Placement(transformation(extent = {{90, -50}, {110, -30}})));
        Modelica.Blocks.Interfaces.BooleanInput enable "true = transfer heat (from the building thermostat / HX controller)" annotation(
          Placement(transformation(extent = {{-20, -110}, {0, -90}})));
        // ------------------------------------------------------------- Variables
        SI.HeatFlowRate Q "Heat transferred, >0 from the primary to the secondary";
        Boolean active "The exchanger is transferring heat";
        SI.Power QCapacity "eps*Cmin*(T_prim,in - T_sec,in) before the on/off decision";
        // --------------------------------------------------------------- Outputs
        Modelica.Blocks.Interfaces.RealOutput TPrimarySupply(final unit = "K", displayUnit = "degC") "Primary inlet temperature" annotation(
          Placement(transformation(extent = {{-20, 90}, {0, 110}})));
        Modelica.Blocks.Interfaces.RealOutput TPrimaryReturn(final unit = "K", displayUnit = "degC") "Primary outlet temperature (district return)" annotation(
          Placement(transformation(extent = {{20, 90}, {40, 110}})));
        Modelica.Blocks.Interfaces.RealOutput TSecondaryReturn(final unit = "K", displayUnit = "degC") "Secondary inlet temperature (house return)" annotation(
          Placement(transformation(extent = {{-40, -110}, {-20, -90}})));
        Modelica.Blocks.Interfaces.RealOutput TSecondarySupply(final unit = "K", displayUnit = "degC") "Secondary outlet temperature (house supply)" annotation(
          Placement(transformation(extent = {{0, -110}, {20, -90}})));
      equation
    // ---- Effectiveness, recomputed every step because m_flowPrimary is an input.
        C1 = max(m_flowPrimary, 1e-4)*cpPrimary;
        Cmin = min(C1, C2);
        Cmax = max(C1, C2);
        Cr = Cmin/Cmax;
        NTU = UA/Cmin;
        epsilon = noEvent(if abs(1 - Cr) < 1e-3 then NTU/(1 + NTU) else (1 - exp(-NTU*(1 - Cr)))/(1 - Cr*exp(-NTU*(1 - Cr))));
        TPrimarySupply = primary_in.T;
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
    // ---- Ports, same convention as Pipes: an inlet only reads T (Q_flow = 0),
    //      an outlet sets T. The secondary node gains Q (house loop).
        primary_in.Q_flow = 0;
        primary_out.T = TPrimaryReturn;
        secondary.Q_flow = -Q;
        annotation(
          Icon(graphics = {Rectangle(extent = {{-70, 50}, {70, -50}}, lineColor = {0, 0, 255}, lineThickness = 1.5, fillColor = {220, 235, 255}, fillPattern = FillPattern.Solid), Line(points = {{-60, 35}, {-20, -35}}, color = {255, 0, 0}, thickness = 2), Line(points = {{-40, 35}, {0, -35}}, color = {255, 0, 0}, thickness = 2), Line(points = {{-20, 35}, {20, -35}}, color = {255, 0, 0}, thickness = 2), Line(points = {{0, 35}, {40, -35}}, color = {0, 0, 255}, thickness = 2), Line(points = {{20, 35}, {60, -35}}, color = {0, 0, 255}, thickness = 2), Line(points = {{-100, 40}, {-70, 40}}, color = {255, 0, 0}, thickness = 2), Line(points = {{70, 40}, {100, 40}}, color = {255, 0, 0}, thickness = 2), Line(points = {{70, -40}, {100, -40}}, color = {0, 0, 255}, thickness = 2), Text(extent = {{-70, 70}, {70, 54}}, textString = "HX"), Text(extent = {{-100, -60}, {100, -88}}, textString = "eps-NTU")}),
          Documentation(info = "<html>
      <p>Counterflow water-to-water heat exchanger, effectiveness-NTU method.</p>
      <ul>
      <li><code>primary_in</code>: connect the <code>port_out</code> of the supply pipe
          (the pipe sets the temperature, the HX reads it).</li>
      <li><code>primary_out</code>: connect the <code>port_in</code> of the return pipe
          (the HX sets <code>TPrimaryReturn</code>, the pipe reads it).</li>
      <li><code>secondary</code>: house loop node (house return water).</li>
      <li><code>m_flowPrimary</code>: primary mass flow from the pump.</li>
      </ul>
      <p><code>Q = eps*Cmin*(T_prim,in - T_sec,in)</code>,
      <code>T_prim,out = T_prim,in - Q/C1</code>,
      <code>T_sec,out = T_sec,in + Q/C2</code>.</p>
      </html>"));
      end HeatExchanger;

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
    end HXController;annotation(
      Icon(graphics = {Rectangle(extent = {{-90, 60}, {90, -60}}, lineColor = {0, 0, 255}, fillColor = {220, 235, 255}, fillPattern = FillPattern.Solid), Line(points = {{-70, 40}, {-30, -40}}, color = {255, 0, 0}, thickness = 2), Line(points = {{-40, 40}, {0, -40}}, color = {255, 0, 0}, thickness = 2), Line(points = {{-10, 40}, {30, -40}}, color = {255, 0, 0}, thickness = 2), Line(points = {{20, 40}, {60, -40}}, color = {0, 0, 255}, thickness = 2), Text(extent = {{-90, -64}, {90, -90}}, textString = "HX")}),
      Documentation(info = "<html>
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

  model DistrictHeatingSystem
    "Aggregated model: weather + ideal district supply + heat exchanger + building (no network/pipes)"
    import SI = Modelica.Units.SI;

    // ---------------------------------------------------------------- Climate
    parameter SI.Temperature TMeanWeather = 283.85 "Annual mean outdoor temperature";
    parameter SI.TemperatureDifference TSeasonAmplitude = 7.3 "January ~4.5 degC, August ~19 degC";
    parameter SI.TemperatureDifference TDailyAmplitude = 4 "Daily swing";
    parameter SI.Time tWarmest = 210*86400 "Warmest day";
    parameter SI.Temperature TStartBuilding = 295.15 "Initial indoor temperature";

    // ------------------------------------------------------- District supply
    parameter SI.Temperature TSupplyDistrict = 358.15 "District supply, 85 degC (ideal: held constant)";

    // -------------------------------------------------------------------- HX
    parameter SI.ThermalConductance UAhx = 250 "UA of the heat exchanger";
    parameter SI.MassFlowRate mPrimary = 0.1 "District water flow";
    parameter SI.MassFlowRate mSecondary = 0.1 "House circuit water flow";

    // ------------------------------------------------------ House water loop
    parameter SI.Volume VSecondary = 0.02 "Water volume of the house circuit";
    parameter SI.Temperature TStartSecondary = 313.15 "Initial house-loop water temperature";

    // ---------------------------------------------------------------- House
    parameter SI.Temperature TSet = 295.15 "Indoor set point";
    parameter SI.TemperatureDifference thermostatBand = 1 "Thermostat band";
    parameter SI.ThermalConductance UAradiator = 200 "UA of the emitters";
    parameter SI.HeatFlowRate QCoolMax = 10e3
      "Cooling capacity that the district cooling network can provide (0 = none)";
    parameter SI.TemperatureDifference comfortBand = 2
      "Comfort limit: |T_in - TSet| must stay below this value";

    // ------------------------------------------------------------- Sub-models
    Demand.WeatherProfile weather(
      TMean = TMeanWeather,
      TSeasonAmplitude = TSeasonAmplitude,
      TDailyAmplitude = TDailyAmplitude,
      tWarmest = tWarmest)
      annotation(Placement(transformation(extent={{-90,40},{-70,60}})));
    Demand.Building building(
      TSet = TSet,
      thermostatBand = thermostatBand,
      UAradiator = UAradiator,
      mSecondary = mSecondary,
      QCoolMax = QCoolMax,
      TStart = TStartBuilding)
      annotation(Placement(transformation(extent={{0,0},{40,40}})));
    HeatExchanger.HeatExchanger hx(
      UA = UAhx,
      m_flowSecondary = mSecondary)
      annotation(Placement(transformation(extent={{-40,-40},{-10,-10}})));
    HeatExchanger.HXController hxControl
      annotation(Placement(transformation(extent={{-40,-80},{-10,-55}})));
    Modelica.Thermal.HeatTransfer.Sources.FixedTemperature districtSupply(final T = TSupplyDistrict)
      "Ideal district network: replace with the plant / network model of the other teams"
      annotation(Placement(transformation(extent={{-90,-35},{-70,-15}})));
    Modelica.Thermal.HeatTransfer.Components.HeatCapacitor secondaryLoop(
      final C = VSecondary*1000*4186,
      T(start = TStartSecondary, fixed = true))
      "Water of the house circuit (one lumped node)"
      annotation(Placement(transformation(extent={{20,-40},{40,-20}})));
    Modelica.Blocks.Sources.Constant primaryFlow(final k = mPrimary)
      "Primary mass flow: replace with the pump output of the network team"
      annotation(Placement(transformation(extent={{-90,-10},{-70,10}})));
    Modelica.Blocks.Sources.BooleanConstant districtAvailable(final k = true)
      "Set to the storage/plant availability signal of the other teams"
      annotation(Placement(transformation(extent={{-90,-80},{-70,-60}})));

    // -------------------------------------------------------- Energy meters
    SI.Energy EHeating(start = 0, fixed = true) "Heat delivered to the house by the radiator";
    SI.Energy EHX(start = 0, fixed = true) "Heat taken from the district network by the HX";
    SI.Energy ECooling(start = 0, fixed = true) "Cooling removed from the house";
    SI.Energy ECoolingDemand(start = 0, fixed = true) "Cooling demand of the envelope";
    SI.Energy EHeatRequest(start = 0, fixed = true)
      "Heat the house would have needed (envelope demand)";
    Real discomfort(unit = "K.s", start = 0, fixed = true)
      "Integral of the temperature outside the comfort band";
    Real comfortFraction(unit = "1") "Fraction of time inside the comfort band";

    // -------------------------------------------------------------- Variables
    SI.Temperature TIn "Indoor temperature";
    SI.HeatFlowRate QHX "Heat exchanger duty";
    SI.Temperature TPrimarySupply "District supply temperature";
    SI.Temperature TPrimaryReturn "District return temperature";
    SI.Temperature TSecondaryReturn "House return temperature";
    SI.Temperature TSecondarySupply "House supply temperature";
    SI.HeatFlowRate QCool "Cooling power removed from the house";

  equation
    // ------------------------------------------------------------ Connections
    connect(weather.TOutdoor, building.TOut);
    connect(weather.solarGain, building.GHI);
    connect(weather.windSpeed, building.windSpeed);

    // --- Secondary network (house circuit): radiator + HX on one water node
    connect(building.fluid, secondaryLoop.port);
    connect(hx.secondary, secondaryLoop.port);

    // --- Primary side: ideal district supply
    connect(districtSupply.port, hx.primary_in);

    // --- Control: house -> controller -> heat exchanger
    connect(building.heatRequest, hxControl.heatRequest);
    connect(districtAvailable.y, hxControl.districtAvailable);
    connect(hx.TPrimarySupply, hxControl.TDistrictSupply);
    connect(hx.TSecondaryReturn, hxControl.THouseReturn);
    connect(hxControl.enable, hx.enable);
    connect(primaryFlow.y, hx.m_flowPrimary);

    // ------------------------------------------------------------- Monitoring
    TIn = building.TIn;
    QHX = hx.Q;
    TPrimarySupply = hx.TPrimarySupply;
    TPrimaryReturn = hx.TPrimaryReturn;
    TSecondaryReturn = hx.TSecondaryReturn;
    TSecondarySupply = hx.TSecondarySupply;
    QCool = building.QCoolDelivered;

    // ---------------------------------------------------------------- Meters
    der(EHeating) = building.QRad;
    der(EHX) = hx.Q;
    der(ECooling) = building.QCoolDelivered;
    der(ECoolingDemand) = building.QCoolDemand;
    der(EHeatRequest) = building.QHeatDemand;
    der(discomfort) = max(0, abs(TIn - TSet) - comfortBand);
    comfortFraction = 1 - discomfort/max(time, 1)/comfortBand;

    annotation(
      experiment(StartTime = 0, StopTime = 604800, Interval = 300, Tolerance = 1e-6),
      Documentation(info="<html>
  <p>Demand + heat exchanger only. The district network is an ideal 85 &deg;C
  source (<code>districtSupply</code>) and the house circuit is one lumped water
  node (<code>secondaryLoop</code>). Pipes, plant and network belong to the other
  teams: connect the supply pipe port_out to <code>hx.primary_in</code> and the return pipe port_in to <code>hx.primary_out</code>, in place of
  <code>districtSupply</code>.</p>
  <p>Over a long run, <code>EHX</code> and <code>EHeating</code> should be
  nearly equal (the loop water stores very little).</p>
  </html>"));
  end DistrictHeatingSystem;annotation(
    uses(Modelica(version = "4.1.0")),
    Icon(graphics = {Rectangle(extent = {{-100, 100}, {100, -100}}, lineColor = {0, 0, 255}, fillColor = {230, 240, 255}, fillPattern = FillPattern.Solid), Line(points = {{-100, 20}, {100, 20}}, color = {0, 0, 255}, thickness = 1), Text(extent = {{-88, 66}, {88, 30}}, textColor = {0, 0, 255}, textString = "SmartGridHX"), Text(extent = {{-88, -20}, {88, -60}}, textString = "demand + HX")}),
    Documentation(info = "<html>
<p>This package contains the models that belong to the <b>demand + heat exchanger</b>
part of the Smart District Heating and Cooling project (MUEER, UPC).</p>

<h4>Structure</h4>
<table border=\"1\" cellspacing=\"0\" cellpadding=\"3\">
<tr><th>Sub-package</th><th>Contents</th></tr>
<tr><td><b>Demand</b></td>
    <td>Weather, building envelope and solar gains, internal gains, radiator,
        thermostat and the complete <code>Building</code> model.</td></tr>
<tr><td><b>HeatExchanger</b></td>
    <td><code>HeatExchanger</code> (counterflow, epsilon-NTU, on/off controlled)
        and <code>HXController</code> (control logic).</td></tr>
<tr><td><b>DistrictHeatingSystem</b></td>
    <td>Aggregating model: weather + plant + HX + building in one simulation.</td></tr>
</table>

<h4>How to use it</h4>
<ol>
<li>Load this file in OMEdit.</li>
<li>Run <code>DistrictHeatingSystem</code> for the complete case.</li>
<li>To couple the network team's pipes, connect their supply pipe
    <code>port_out</code> to <code>hx.primary_in</code>, <code>hx.primary_out</code>
    to their return pipe <code>port_in</code>, and the pump mass flow to
    <code>hx.m_flowPrimary</code>.</li>
</ol>

<h4>Connector convention</h4>
<p>Heat ports are <code>Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a</code>/<code>HeatPort_b</code>,
as recommended in the course notes. At every port <code>Q_flow</code> is positive when
heat flows <b>into</b> the component that owns the port; the sum of all <code>Q_flow</code>
at a connection is zero.</p>

<p>The water networks are represented as <b>lumped loops</b>: one thermal node per
loop, whose temperature is the <b>mean water temperature</b> of that loop. Heat
exchanges are written as <code>Q = G*(T_a - T_b)</code>, i.e. every block always
couples <b>two different nodes</b>. This is what makes the model well posed with
HeatPort connectors (a HeatPort cannot carry the enthalpy flux of a fluid stream
in series, only a heat flow between two nodes). The supply and return
temperatures of every loop are then computed from the duty and the mass flow:
<code>T_supply = T_mean + Q/(2*m_flow*cp)</code>,
<code>T_return = T_mean - Q/(2*m_flow*cp)</code>.</p>

</html>"));
end SmartGridHX;
