package Village
  "Scale the single-house model up to a village of nHouses houses"

  model VillageDemand
    "Whole village seen from the network: ONE inlet heat port (supply pipe) and ONE outlet heat port (return pipe)"
    import SI = Modelica.Units.SI;

    // ----------------------------------------------------------------- Village
    parameter Integer nHouses(min = 1) = 200 "Number of houses in the village";
    parameter Integer nGroups(min = 1) = 4
      "Representative houses actually simulated; each one stands for nHouses/nGroups identical houses";
    final parameter Real housesPerGroup = nHouses/nGroups "Houses represented by each simulated house";
    parameter SI.MassFlowRate mPrimaryHouse = 0.1 "District water flow through one house HX while it is heating";
    parameter SI.SpecificHeatCapacity cpWater = 4185;

    // ------------------------------------------------------------- One house
    parameter SI.ThermalConductance UAhx = 250 "UA of one house heat exchanger";
    parameter SI.MassFlowRate mSecondary = 0.1 "House circuit water flow";
    parameter SI.Volume VSecondary = 0.02 "Water volume of one house circuit";
    parameter SI.Temperature TStartSecondary = 313.15;
    parameter SI.Temperature TSet = 295.15 "Mean indoor set point of the village";
    parameter SI.TemperatureDifference dTSetSpread = 0.6
      "Set points of the groups are spread over TSet +- dTSetSpread/2 (diversity of the thermostats)";
    parameter SI.TemperatureDifference thermostatBand = 1;
    parameter SI.ThermalConductance UAradiator = 200;
    parameter SI.HeatFlowRate QCoolMax = 10e3;
    final parameter SI.Temperature TSetGroup[nGroups] = {TSet + (if nGroups > 1 then dTSetSpread*((i - 1)/(nGroups - 1) - 0.5) else 0) for i in 1:nGroups}
      "Set point of each group";
    parameter SI.Temperature TStartBuilding[nGroups] = {TSetGroup[i] + thermostatBand*((i - 1)/nGroups - 0.5) for i in 1:nGroups}
      "Initial indoor temperature of each group (spread inside the band so the thermostats do not switch together)";

    // ------------------------------------------------------------- Connectors
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_in
      "Village inlet: connect supplyPipe.port_out (only reads T, Q_flow = 0)" annotation(
      Placement(transformation(extent = {{-110, 30}, {-90, 50}})));
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_out
      "Village outlet: connect returnPipe.port_in (sets the mixed return temperature)" annotation(
      Placement(transformation(extent = {{90, 30}, {110, 50}})));
    Modelica.Blocks.Interfaces.RealInput m_flow(unit = "kg/s")
      "Primary flow actually delivered by the pump to the village" annotation(
      Placement(transformation(origin = {-40, 120}, extent = {{-20, -20}, {20, 20}}, rotation = -90)));
    Modelica.Blocks.Interfaces.RealOutput m_flow_request(unit = "kg/s")
      "Primary flow asked by the village = flow of all houses that are heating (use it as pump set point)" annotation(
      Placement(transformation(origin = {40, 110}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    Modelica.Blocks.Interfaces.RealInput TOut(unit = "K", displayUnit = "degC") "Outdoor temperature" annotation(
      Placement(transformation(extent = {{-140, -20}, {-100, 20}})));
    Modelica.Blocks.Interfaces.RealInput GHI(unit = "W/m2") "Global horizontal irradiance" annotation(
      Placement(transformation(extent = {{-140, -60}, {-100, -20}})));
    Modelica.Blocks.Interfaces.RealInput windSpeed(unit = "m/s") "Wind speed" annotation(
      Placement(transformation(extent = {{-140, -100}, {-100, -60}})));
    Modelica.Blocks.Interfaces.BooleanInput districtAvailable "true = network at supply temperature (control system)" annotation(
      Placement(transformation(origin = {0, -120}, extent = {{-20, -20}, {20, 20}}, rotation = 90)));
    Modelica.Blocks.Interfaces.RealOutput QDelivered(unit = "W") "Heat taken from the network by all the houses" annotation(
      Placement(transformation(extent = {{100, -30}, {120, -10}})));
    Modelica.Blocks.Interfaces.RealOutput QCool(unit = "W") "Cooling delivered to all the houses (cold side demand)" annotation(
      Placement(transformation(extent = {{100, -70}, {120, -50}})));

    // ------------------------------------------------------------- Sub-models
    SmartGridHX.HeatExchanger.HeatExchanger hx[nGroups](each UA = UAhx, each m_flowSecondary = mSecondary, each cpPrimary = cpWater) annotation(
      Placement(transformation(extent = {{-30, 10}, {30, 70}})));
    SmartGridHX.HeatExchanger.HXController hxControl[nGroups] annotation(
      Placement(transformation(extent = {{-30, -80}, {0, -50}})));
    SmartGridHX.Demand.Building building[nGroups](TSet = TSetGroup, each thermostatBand = thermostatBand,
      each UAradiator = UAradiator, each mSecondary = mSecondary, each QCoolMax = QCoolMax, TStart = TStartBuilding) annotation(
      Placement(transformation(extent = {{50, -70}, {90, -30}})));
    Modelica.Thermal.HeatTransfer.Components.HeatCapacitor secondaryLoop[nGroups](
      each final C = VSecondary*1000*4186, each T(start = TStartSecondary, fixed = true)) "Water of each house circuit" annotation(
      Placement(transformation(extent = {{50, 0}, {70, 20}})));
    // --- Fan-out blocks: one network / one weather signal -> every house group
    Modelica.Thermal.HeatTransfer.Components.ThermalCollector supplySplit(final m = nGroups)
      "All the houses read the supply temperature of port_in" annotation(
      Placement(transformation(origin = {-60, 52}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Blocks.Routing.Replicator repTOut(final nout = nGroups) annotation(
      Placement(transformation(extent = {{22, -41}, {32, -31}})));
    Modelica.Blocks.Routing.Replicator repGHI(final nout = nGroups) annotation(
      Placement(transformation(extent = {{22, -53}, {32, -43}})));
    Modelica.Blocks.Routing.Replicator repWind(final nout = nGroups) annotation(
      Placement(transformation(extent = {{22, -65}, {32, -55}})));
    Modelica.Blocks.Routing.BooleanReplicator repAvailable(final nout = nGroups) annotation(
      Placement(transformation(extent = {{-56, -76}, {-46, -66}})));

    // -------------------------------------------------------------- Variables
    Real supplyRatio "Fraction of the requested flow that the pump really delivers (1 normally, 0 if the pump is off)";
    SI.MassFlowRate mHeating "Primary flow through the HX of the houses that are heating";
    SI.MassFlowRate mBypass "Flow that is not used by any house (minimum pump flow), mixed back at supply temperature";
    SI.Temperature TSupply "Supply temperature at the village inlet";
    SI.Temperature TReturn "Mixed return temperature at the village outlet";
    Real nHousesHeating "Number of houses whose HX is transferring heat";
    SI.Temperature TInMean "Mean indoor temperature of the village";
    SI.Temperature TInMin "Coldest group";
    SI.Temperature TInMax "Warmest group";

  equation
    // ---- Network side: every house reads the same supply temperature
    connect(port_in, supplySplit.port_b) annotation(
      Line(points = {{-100, 40}, {-80, 40}, {-80, 52}, {-70, 52}}, color = {191, 0, 0}));
    connect(supplySplit.port_a, hx.primary_in) annotation(
      Line(points = {{-50, 52}, {-30, 52}}, color = {191, 0, 0}));
    // Flow through each house HX (only while it is heating)
    hx.m_flowPrimary = {if hxControl[i].enable then mPrimaryHouse*supplyRatio else 0 for i in 1:nGroups};
    // ---- Weather (one signal -> every group)
    connect(TOut, repTOut.u) annotation(
      Line(points = {{-120, 0}, {17, 0}, {17, -36}, {21, -36}}, color = {0, 0, 127}));
    connect(GHI, repGHI.u) annotation(
      Line(points = {{-120, -40}, {15, -40}, {15, -48}, {21, -48}}, color = {0, 0, 127}));
    connect(windSpeed, repWind.u) annotation(
      Line(points = {{-120, -80}, {-65, -80}, {-65, -90}, {19, -90}, {19, -60}, {21, -60}}, color = {0, 0, 127}));
    connect(repTOut.y, building.TOut) annotation(
      Line(points = {{32.5, -36}, {42, -36}}, color = {0, 0, 127}));
    connect(repGHI.y, building.GHI) annotation(
      Line(points = {{32.5, -48}, {42, -48}}, color = {0, 0, 127}));
    connect(repWind.y, building.windSpeed) annotation(
      Line(points = {{32.5, -60}, {42, -60}}, color = {0, 0, 127}));
    // ---- House circuit: HX and radiator on the same water node
    connect(hx.secondary, secondaryLoop.port) annotation(
      Line(points = {{30, 28}, {40, 28}, {40, -5}, {60, -5}, {60, 0}}, color = {191, 0, 0}));
    connect(building.fluid, secondaryLoop.port) annotation(
      Line(points = {{96, -50}, {98, -50}, {98, -5}, {60, -5}, {60, 0}}, color = {191, 0, 0}));
    // ---- Control
    connect(building.heatRequest, hxControl.heatRequest) annotation(
      Line(points = {{92, -66}, {96, -66}, {96, -85}, {-35, -85}, {-35, -56}, {-30, -56}}, color = {255, 0, 255}));
    connect(districtAvailable, repAvailable.u) annotation(
      Line(points = {{0, -120}, {0, -95}, {-62, -95}, {-62, -71}, {-57, -71}}, color = {255, 0, 255}));
    connect(repAvailable.y, hxControl.districtAvailable) annotation(
      Line(points = {{-45.5, -71}, {-30, -71}}, color = {255, 0, 255}));
    connect(hx.TPrimarySupply, hxControl.TDistrictSupply) annotation(
      Line(points = {{-3, 70}, {-3, 80}, {-40, 80}, {-40, -62}, {-30, -62}}, color = {0, 0, 127}));
    connect(hx.TSecondaryReturn, hxControl.THouseReturn) annotation(
      Line(points = {{-9, 10}, {-9, 5}, {-44, 5}, {-44, -68}, {-30, -68}}, color = {0, 0, 127}));
    connect(hxControl.enable, hx.enable) annotation(
      Line(points = {{1.5, -65}, {8, -65}, {8, 4}, {-3, 4}, {-3, 10}}, color = {255, 0, 255}));

    // ---- Flow asked by the village (discrete: changes only when a thermostat switches)
    m_flow_request = housesPerGroup*mPrimaryHouse*sum(if hxControl[i].enable then 1 else 0 for i in 1:nGroups);
    supplyRatio = min(1, m_flow/max(m_flow_request, 1e-6));
    mHeating = housesPerGroup*sum(hx[i].m_flowPrimary for i in 1:nGroups);
    mBypass = max(0, m_flow - mHeating);

    // ---- Temperatures at the two ports
    TSupply = port_in.T;
    // Adiabatic mixing of the HX outlets and the bypass (1e-6 keeps it defined when the pump is off)
    TReturn = (housesPerGroup*sum(hx[i].m_flowPrimary*hx[i].TPrimaryReturn for i in 1:nGroups) + (mBypass + 1e-6)*TSupply)/(mHeating + mBypass + 1e-6);
    port_out.T = TReturn;

    // ---- Village totals
    QDelivered = housesPerGroup*sum(hx.Q);
    QCool = housesPerGroup*sum(building.QCoolDelivered);
    nHousesHeating = housesPerGroup*sum(if hx[i].active then 1 else 0 for i in 1:nGroups);
    TInMean = sum(building.TIn)/nGroups;
    TInMin = min(building.TIn);
    TInMax = max(building.TIn);

    annotation(
      Icon(graphics = {Rectangle(extent = {{-100, 100}, {100, -100}}, lineColor = {120, 60, 20}, fillColor = {255, 250, 240}, fillPattern = FillPattern.Solid),
        Polygon(points = {{-80, -60}, {-80, 0}, {-55, 25}, {-30, 0}, {-30, -60}, {-80, -60}}, lineColor = {120, 60, 20}, fillColor = {250, 235, 210}, fillPattern = FillPattern.Solid),
        Polygon(points = {{-25, -60}, {-25, 0}, {0, 25}, {25, 0}, {25, -60}, {-25, -60}}, lineColor = {120, 60, 20}, fillColor = {250, 235, 210}, fillPattern = FillPattern.Solid),
        Polygon(points = {{30, -60}, {30, 0}, {55, 25}, {80, 0}, {80, -60}, {30, -60}}, lineColor = {120, 60, 20}, fillColor = {250, 235, 210}, fillPattern = FillPattern.Solid),
        Line(points = {{-100, 40}, {-60, 40}}, color = {255, 0, 0}, thickness = 1), Line(points = {{60, 40}, {100, 40}}, color = {0, 0, 255}, thickness = 1),
        Text(extent = {{-100, 90}, {100, 60}}, textString = "Village x%nHouses")}),
      Documentation(info = "<html>
<p>Demand of the whole village with the two network connections:</p>
<ul>
<li><code>port_in</code>: from <code>supplyPipe.port_out</code>. All the houses read the
supply temperature here.</li>
<li><code>port_out</code>: to <code>returnPipe.port_in</code>. Sets the <b>mixed return
temperature</b> of all the houses plus the bypass flow.</li>
</ul>
<p>Same port convention as <code>Pipes</code> and <code>HeatExchanger</code>: the
temperature travels with the water. An inlet only reads <code>T</code> (<code>Q_flow = 0</code>);
an outlet sets <code>T</code>.</p>
<h4>Diversity</h4>
<p>If one representative house is simply multiplied by <code>nHouses</code>, all the
thermostats switch at the same moment and the plant sees 0 &harr; 2 MW steps. Here
<code>nGroups</code> houses are simulated. Each one stands for
<code>nHouses/nGroups</code> houses and has a slightly different set point and initial
temperature, so the groups switch at different times.</p>
<h4>Flow</h4>
<p>Every house that is heating takes <code>mPrimaryHouse</code>. The sum is
<code>m_flow_request</code>, which is the set point of the variable-speed pump. If the
pump gives more (minimum flow), the excess bypasses the houses and returns at supply
temperature. If it gives less, the flow is shared out with <code>supplyRatio</code>.</p>
</html>"));
  end VillageDemand;

  block VariableFlowPump
    "Network pump: follows the flow request of the village, with minimum flow and on/off command from the control system"
    import SI = Modelica.Units.SI;
    parameter SI.MassFlowRate m_flow_max = 20 "Maximum (design) flow";
    parameter SI.MassFlowRate m_flow_min = 2 "Minimum flow, keeps the supply pipe warm when nobody is heating";
    parameter Boolean variableFlow = true "false = always m_flow_max when on (same as PumpModel)";
    Modelica.Blocks.Interfaces.BooleanInput turn_on "From ControlSystem" annotation(
      Placement(transformation(extent = {{-140, -60}, {-100, -20}})));
    Modelica.Blocks.Interfaces.RealInput m_flow_set(unit = "kg/s") "Flow request (VillageDemand.m_flow_request)" annotation(
      Placement(transformation(extent = {{-140, 20}, {-100, 60}})));
    Modelica.Blocks.Interfaces.RealOutput m_flow(unit = "kg/s", start = m_flow_min) "Flow delivered to the network" annotation(
      Placement(transformation(extent = {{100, -10}, {120, 10}})));
  equation
    m_flow = if not turn_on then 0 elseif variableFlow then max(m_flow_min, min(m_flow_max, m_flow_set)) else m_flow_max;
    annotation(
      Icon(graphics = {Ellipse(extent = {{-100, 100}, {100, -100}}, fillColor = {134, 180, 255}, fillPattern = FillPattern.Solid), Polygon(points = {{100, 0}, {0, 100}, {0, -100}, {100, 0}}, lineThickness = 1), Text(extent = {{-90, -20}, {0, -60}}, textString = "var")}));
  end VariableFlowPump;

  model HeatPortMultiplier
    "(Not used any more by VillageDistrictHeating) Same temperature, heat flow scaled by nHouses"
    parameter Real nHouses(min = 1) = 200 "Number of identical houses fed in parallel";
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_village
      "Network side: connect to a pipe port" annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_house
      "House side: connect to the heat exchanger of one house" annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
  equation
    port_village.T = port_house.T;
    port_village.Q_flow + nHouses*port_house.Q_flow = 0;
    annotation(
      Icon(graphics = {Rectangle(extent = {{-90, 40}, {90, -40}}, lineColor = {191, 0, 0}, fillColor = {255, 230, 230}, fillPattern = FillPattern.Solid), Text(extent = {{-80, 30}, {80, -30}}, textString = "x%nHouses")}),
      Documentation(info = "<html>
<p>Kept for reference. With the port convention of the project (an inlet only reads
<code>T</code>, so <code>Q_flow = 0</code>) the heat flow through this block is always zero.
<code>VillageDemand</code> now does the scaling on the flows and the powers.</p>
</html>"));
  end HeatPortMultiplier;

  block FlowDivider
    "(Not used any more by VillageDistrictHeating) Village mass flow -> mass flow of ONE house"
    parameter Real nHouses(min = 1) = 200 "Number of identical houses fed in parallel";
    Modelica.Blocks.Interfaces.RealInput m_flow_village(unit = "kg/s")
      "Total network flow, from the pump" annotation(
      Placement(transformation(extent = {{-140, -20}, {-100, 20}})));
    Modelica.Blocks.Interfaces.RealOutput m_flow_house(unit = "kg/s")
      "Flow through one house heat exchanger" annotation(
      Placement(transformation(extent = {{100, -10}, {120, 10}})));
  equation
    m_flow_house = m_flow_village/nHouses;
    annotation(
      Icon(graphics = {Rectangle(extent = {{-100, 40}, {100, -40}}, lineColor = {0, 0, 127}, fillColor = {230, 240, 255}, fillPattern = FillPattern.Solid), Text(extent = {{-90, 30}, {90, -30}}, textString = "/%nHouses")}));
  end FlowDivider;

  model VillageDistrictHeating
    "MAIN MODEL: ideal plant + variable-flow pump + supply/return pipes + village (nHouses, two heat ports)"
    import SI = Modelica.Units.SI;

    // ----------------------------------------------------------------- Village
    parameter Integer nHouses(min = 1) = 200 "Number of houses in the village";
    parameter Integer nGroups(min = 1) = 4 "Representative houses simulated (diversity)";
    parameter SI.MassFlowRate mPrimaryHouse = 0.1 "District water flow per heating house";
    final parameter SI.MassFlowRate mPrimaryVillage = nHouses*mPrimaryHouse "Design pump flow (all houses heating)";
    parameter Real minFlowFraction = 0.1 "Minimum pump flow as a fraction of the design flow";
    parameter Boolean variableFlow = true "false = pump always at design flow (old behaviour)";

    // ------------------------------------------------------------------- Plant
    parameter SI.Temperature TSupplyPlant = 358.15 "Plant supply, 85 degC (ideal, constant)";
    parameter SI.SpecificHeatCapacity cpWater = 4185;

    // ------------------------------------------------------------------- Pipes
    parameter SI.Length LSupply = 1000 "Supply pipe length";
    parameter SI.Length LReturn = 750 "Return pipe length";
    parameter SI.Length DInternal = 0.2 "Pipe internal diameter (size it for mPrimaryVillage)";
    parameter SI.Length DExternal = 0.22 "Pipe external diameter";
    // CHANGED 2026-12-18: pipe insulation. It was Thickness = 0.00045 m (0.45 mm)
    // and Heat_Conductivity_Isol = 0.0025 W/(m.K), most likely unit slips: the
    // pipes lost 37 % of the plant energy over the year. Typical pre-insulated
    // district heating pipes: ~45 mm of PUR foam with k ~ 0.025 W/(m.K).
    parameter SI.Length insulationThickness = 0.045 "Pipe insulation thickness, 45 mm (was 0.00045 m)";
    parameter SI.ThermalConductivity kInsulation = 0.025 "Insulation conductivity, PUR foam (was 0.0025 W/(m.K))";

    // ------------------------------------------------------------------ Climate
    parameter SI.Temperature TMeanWeather = 283.85;
    parameter SI.TemperatureDifference TSeasonAmplitude = 7.3;
    parameter SI.TemperatureDifference TDailyAmplitude = 4;
    parameter SI.Time tWarmest = 210*86400;

    // ------------------------------------------------------------- One house
    parameter SI.ThermalConductance UAhx = 250 "UA of one house heat exchanger";
    parameter SI.MassFlowRate mSecondary = 0.1 "House circuit water flow";
    parameter SI.Volume VSecondary = 0.02 "Water volume of the house circuit";
    parameter SI.Temperature TStartSecondary = 313.15;
    parameter SI.Temperature TSet = 295.15;
    parameter SI.TemperatureDifference thermostatBand = 1;
    parameter SI.ThermalConductance UAradiator = 200;
    parameter SI.HeatFlowRate QCoolMax = 10e3;

    // ============================================================ Network side
    SmartGridHX.Demand.WeatherProfile weather(
      TMean = TMeanWeather, TSeasonAmplitude = TSeasonAmplitude,
      TDailyAmplitude = TDailyAmplitude, tWarmest = tWarmest) annotation(
      Placement(transformation(extent = {{-100, 70}, {-80, 90}})));
    Modelica.Thermal.HeatTransfer.Sources.FixedTemperature plant(final T = TSupplyPlant)
      "Ideal plant: replace with the CicleGas2 central" annotation(
      Placement(transformation(extent = {{-100, 30}, {-80, 50}})));
    VariableFlowPump pump(m_flow_max = mPrimaryVillage, m_flow_min = minFlowFraction*mPrimaryVillage,
      variableFlow = variableFlow) "Pumps the flow of the WHOLE village" annotation(
      Placement(transformation(extent = {{-60, -10}, {-40, 10}})));
    ControlSystem control(n = 1, t_startup = 600) "Watches the supply temperature delivered to the village (t_startup: avoids the cold-pipe trip at t = 0)" annotation(
      Placement(transformation(extent = {{-100, -50}, {-80, -30}})));
    Pipes supplyPipe(Pipes_lenght = LSupply, Internal_diameter = DInternal, External_diameter = DExternal,
      Burial_Depth = 3, Distance_pipes = 1.5, Thickness = insulationThickness, Heat_Conductivity_Isol = kInsulation,
      CpWater = cpWater, Density_Water = 1000, Soil_Thermal_Conductivity = 1) annotation(
      Placement(transformation(extent = {{-60, 30}, {-40, 50}})));
    Pipes returnPipe(Pipes_lenght = LReturn, Internal_diameter = DInternal, External_diameter = DExternal,
      Burial_Depth = 3, Distance_pipes = 1.5, Thickness = insulationThickness, Heat_Conductivity_Isol = kInsulation,
      CpWater = cpWater, Density_Water = 1000, Soil_Thermal_Conductivity = 1) annotation(
      Placement(transformation(extent = {{40, 30}, {60, 50}})));

    // ================================================================ Village
    VillageDemand village(nHouses = nHouses, nGroups = nGroups, mPrimaryHouse = mPrimaryHouse, cpWater = cpWater,
      UAhx = UAhx, mSecondary = mSecondary, VSecondary = VSecondary, TStartSecondary = TStartSecondary,
      TSet = TSet, thermostatBand = thermostatBand, UAradiator = UAradiator, QCoolMax = QCoolMax) annotation(
      Placement(transformation(extent = {{-15, 20}, {15, 50}})));

    // ============================================================ Village totals
    SI.HeatFlowRate QVillage "Heat delivered to all houses";
    SI.HeatFlowRate QCoolVillage "Cooling delivered to all houses";
    SI.HeatFlowRate QPipeLosses "Heat lost by supply + return pipes";
    SI.HeatFlowRate QPlant "Heat the plant must supply = m_village*cp*(TSupply - TReturn)";
    SI.Temperature TReturnPlant "Water temperature back at the plant";
    SI.Energy EVillage(start = 0, fixed = true) "Energy delivered to the village";
    SI.Energy ECoolVillage(start = 0, fixed = true) "Cooling energy delivered to the village";
    SI.Energy EPipeLosses(start = 0, fixed = true) "Energy lost in the pipes";
    SI.Energy EPlant(start = 0, fixed = true) "Energy supplied by the plant";

  equation
    // CHANGED 2026-12-18: added Line annotations to every connect below so OMEdit
    // draws the wires of the diagram. Drawing only: the equations are unchanged.
    // ------------------------------------------------ Weather
    connect(weather.TGround, supplyPipe.TGround_in) annotation(
      Line(points = {{-79, 70}, {-70, 70}, {-70, 24}, {-50, 24}, {-50, 29}}, color = {0, 0, 127}));
    connect(weather.TGround, returnPipe.TGround_in) annotation(
      Line(points = {{-79, 70}, {-74, 70}, {-74, 94}, {70, 94}, {70, 22}, {50, 22}, {50, 29}}, color = {0, 0, 127}));
    connect(weather.TOutdoor, village.TOut) annotation(
      Line(points = {{-79, 85}, {-22, 85}, {-22, 35}, {-18, 35}}, color = {0, 0, 127}));
    connect(weather.solarGain, village.GHI) annotation(
      Line(points = {{-79, 80}, {-24, 80}, {-24, 29}, {-18, 29}}, color = {0, 0, 127}));
    connect(weather.windSpeed, village.windSpeed) annotation(
      Line(points = {{-79, 75}, {-26, 75}, {-26, 23}, {-18, 23}}, color = {0, 0, 127}));

    // ------------------------------------------------ Network: plant -> supply pipe -> village -> return pipe
    connect(plant.port, supplyPipe.port_in) annotation(
      Line(points = {{-80, 40}, {-60, 40}}, color = {191, 0, 0}));
    connect(supplyPipe.port_out, village.port_in) annotation(
      Line(points = {{-40, 40}, {-20, 40}, {-20, 41}, {-15, 41}}, color = {191, 0, 0}));
    connect(village.port_out, returnPipe.port_in) annotation(
      Line(points = {{15, 41}, {28, 41}, {28, 40}, {40, 40}}, color = {191, 0, 0}));
    connect(supplyPipe.port_out, control.port[1]) annotation(
      Line(points = {{-40, 40}, {-30, 40}, {-30, -40}, {-80, -40}}, color = {191, 0, 0}));

    // ------------------------------------------------ Flow and control
    connect(village.m_flow_request, pump.m_flow_set) annotation(
      Line(points = {{6, 51.5}, {6, 64}, {-66, 64}, {-66, 4}, {-62, 4}}, color = {0, 0, 127}));
    connect(control.turn_on, pump.turn_on) annotation(
      Line(points = {{-90, -29}, {-90, -4}, {-62, -4}}, color = {255, 0, 255}));
    connect(pump.m_flow, supplyPipe.m_flow) annotation(
      Line(points = {{-39, 0}, {-36, 0}, {-36, 60}, {-50, 60}, {-50, 51}}, color = {0, 0, 127}));
    connect(pump.m_flow, returnPipe.m_flow) annotation(
      Line(points = {{-39, 0}, {36, 0}, {36, 60}, {50, 60}, {50, 51}}, color = {0, 0, 127}));
    connect(pump.m_flow, village.m_flow) annotation(
      Line(points = {{-39, 0}, {-36, 0}, {-36, 60}, {-6, 60}, {-6, 53}}, color = {0, 0, 127}));
    connect(control.turn_on, village.districtAvailable) annotation(
      Line(points = {{-90, -29}, {-90, -20}, {0, -20}, {0, 17}}, color = {255, 0, 255}));

    // ------------------------------------------------ Village totals
    QVillage = village.QDelivered;
    QCoolVillage = village.QCool;
    QPipeLosses = supplyPipe.Heat_Loss_Total + returnPipe.Heat_Loss_Total;
    TReturnPlant = returnPipe.port_out.T;
    QPlant = pump.m_flow*cpWater*(TSupplyPlant - TReturnPlant);
    der(EVillage) = QVillage;
    der(ECoolVillage) = QCoolVillage;
    der(EPipeLosses) = QPipeLosses;
    der(EPlant) = QPlant;

    annotation(
      experiment(StartTime = 0, StopTime = 604800, Interval = 300, Tolerance = 1e-6),
      Documentation(info = "<html>
<p>Main model of the village:</p>
<p><code>plant -&gt; supplyPipe -&gt; village.port_in | village.port_out -&gt; returnPipe</code></p>
<ul>
<li><code>village</code> (<code>VillageDemand</code>) contains <code>nGroups</code> houses
(HX + building). Each one stands for <code>nHouses/nGroups</code> houses.</li>
<li>The pump follows <code>village.m_flow_request</code>, with a minimum flow. Set
<code>variableFlow = false</code> to go back to a constant design flow.</li>
<li><code>control</code> stops the pump and tells the houses that the network is not
available when the supply temperature leaves [60, 115] &deg;C.</li>
</ul>
<p>Check: <code>EPlant &asymp; EVillage + EPipeLosses</code>.</p>
</html>"));
  end VillageDistrictHeating;

  model VillageDistrictHeatingYear "Same main model, one full year"
    extends VillageDistrictHeating;
    annotation(experiment(StartTime = 0, StopTime = 31536000, Interval = 3600, Tolerance = 1e-6));
  end VillageDistrictHeatingYear;

  annotation(uses(Modelica(version = "4.1.0")));
end Village;
