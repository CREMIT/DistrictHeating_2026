model CompleteDistrict
  "Complete district: heat supply + storage -> supply pipe -> village (200 houses) -> return pipe"
  // CHANGED 2026-12-18: model rebuilt after testing the version merged in class.
  // Problems of the previous version:
  //  1. HeatPortScaler (k = 1/2000 and k = 2000) scaled the TEMPERATURE
  //     (port_b.T = k*port_a.T): 85 degC left the plant and entered the pipe at
  //     0.18 K, and the tank received ~550000 K. The tank assert failed at t = 0,
  //     the pump never ran and the simulation aborted after ~27 h.
  //     With the project convention (inlets read T, Q_flow = 0) there is no heat
  //     flow to scale anyway: flows and powers must be multiplied, not T.
  //  2. One house (HX for 0.1 kg/s, ~6 kW) on a network sized for ~2 MW and
  //     24 kg/s. Replaced building + heatExchanger + hXController + both scalers
  //     by Village.VillageDemand (200 houses in 4 groups, with diversity).
  //  3. ControlSystem(n = 2) measured at the OUTLET of both pipes. When the pump
  //     stops, Pipes gives the ground temperature at its outlet, the control sees
  //     < 60 degC and never restarts the pump (lock-up). The return pipe also
  //     runs at 57-70 degC, below T_min = 60 degC. Now: n = 1, measured at the
  //     plant outlet, with t_startup = 600 s.
  //  4. Pump: constant 20 kg/s (200 houses x 0.1 kg/s). With variable flow the
  //     pump jumps 5 kg/s whenever a group of 50 houses switches, and the
  //     Modelica.Fluid solver inside HeatSupplyStorage fails at the first jump.
  //  5. Pipes: DN200 (was DN300, oversized for 20 kg/s) with 45 mm of PUR
  //     insulation; weather ground temperature at the burial depth (1.0 m) and
  //     Poulsbo climate parameters (same as Village.VillageDistrictHeating).
  // Needs: CicleGas2_Bloque.mo (main branch), Pipes.mo, ControlSystem.mo,
  //        SmartGridHX.mo and Village.mo.
  import SI = Modelica.Units.SI;
  parameter Integer nHouses(min = 1) = 200 "Number of houses in the village";
  parameter Integer nGroups(min = 1) = 4 "Representative houses simulated (diversity)";
  parameter SI.MassFlowRate mPrimaryHouse = 0.1 "District water flow per heating house";
  final parameter SI.MassFlowRate mDesign = nHouses*mPrimaryHouse "Design network flow (20 kg/s)";
  parameter SI.Length pipeLength = 1000 "Length of each pipe";
  parameter SI.Length burialDepth = 1.0 "Burial depth of the pipes (also used for TGround)";
  // SENSITIVITY STUDY: pipe parameters at top level, the same for supply and return
  parameter SI.Length pipeDi = 0.2101 "Internal diameter (DN200)";
  parameter SI.Length pipeDo = 0.2191 "External diameter (DN200); change together with pipeDi";
  parameter SI.Length insulationThickness = 0.045;
  parameter SI.ThermalConductivity lambdaInsulation = 0.025;
  parameter SI.ThermalConductivity lambdaSoil = 1.5;
  parameter SI.Length pipeDistance = 1 "Distance between the axes of supply and return";
  parameter Boolean includeInteraction = true "Thermal interaction supply-return" annotation(Evaluate = true);
  // ================================================================ Components
  SmartGridHX.Demand.WeatherProfile weatherProfile(TMean = 283.85, TSeasonAmplitude = 7.3, TDailyAmplitude = 4, tWarmest = 210*86400, depth = burialDepth) "Poulsbo climate" annotation(
    Placement(transformation(extent = {{-200, -100}, {-160, -60}})));
  CicleGas2.HeatSupplyStorage heatSupplyStorage "Combined cycle + stratified tank + cooling tower" annotation(
    Placement(transformation(extent = {{-180, -20}, {-120, 40}})));
  Village.VariableFlowPump pump(m_flow_max = mDesign, m_flow_min = 0.1*mDesign, variableFlow = false) "Network pump, constant design flow when on" annotation(
    Placement(transformation(extent = {{-80, 60}, {-60, 80}})));
  ControlSystem controlSystem(n = 1, t_startup = 600) "Stops the pump if the plant supply leaves 60-115 degC" annotation(
    Placement(transformation(extent = {{-200, 60}, {-160, 100}})));
  Pipes pipes(Pipes_lenght = pipeLength, Internal_diameter = pipeDi, External_diameter = pipeDo, Burial_Depth = burialDepth, Distance_pipes = pipeDistance, Thickness = insulationThickness, Heat_Conductivity_Isol = lambdaInsulation, Soil_Thermal_Conductivity = lambdaSoil, includeInteraction = includeInteraction) "Supply pipe" annotation(
    Placement(transformation(extent = {{-80, 0}, {-40, 40}})));
  Pipes pipes1(Pipes_lenght = pipeLength, Internal_diameter = pipeDi, External_diameter = pipeDo, Burial_Depth = burialDepth, Distance_pipes = pipeDistance, Thickness = insulationThickness, Heat_Conductivity_Isol = lambdaInsulation, Soil_Thermal_Conductivity = lambdaSoil, includeInteraction = includeInteraction) "Return pipe" annotation(
    Placement(transformation(extent = {{40, -80}, {0, -40}})));
  Village.VillageDemand village(nHouses = nHouses, nGroups = nGroups, mPrimaryHouse = mPrimaryHouse) "200 houses: HX + controller + building each" annotation(
    Placement(transformation(extent = {{-10, -10}, {50, 50}})));
  Modelica.Blocks.Interfaces.RealOutput supplyTemperature(unit = "K") "Inlet of the supply pipe";
  Modelica.Blocks.Interfaces.RealOutput returnTemperature(unit = "K") "Inlet of the return pipe";
  // ================================================================ Results
  SI.Energy EPlant(start = 0, fixed = true) "Heat delivered by the plant to the network";
  SI.Energy EVillage(start = 0, fixed = true) "Heat delivered to the houses";
  SI.Energy EPipeLosses(start = 0, fixed = true) "Heat lost in both pipes";
  SI.Energy EFuel(start = 0, fixed = true) "Fuel energy (LHV)";
  SI.Energy EElectricity(start = 0, fixed = true) "Net electricity produced";
  SI.Energy ERejected(start = 0, fixed = true) "Heat dumped in the cooling tower";
  Real efficiency(unit = "1") "(electricity + heat delivered to the houses) / fuel, cumulative";
equation
  // ---------------------------------------------- Network loop
  connect(heatSupplyStorage.port_supply, pipes.port_in) annotation(
    Line(points = {{-120, 22}, {-100, 22}, {-100, 20}, {-80, 20}}, color = {191, 0, 0}));
  connect(pipes.port_out, village.port_in) annotation(
    Line(points = {{-40, 20}, {-26, 20}, {-26, 32}, {-10, 32}}, color = {191, 0, 0}));
  connect(village.port_out, pipes1.port_in) annotation(
    Line(points = {{50, 32}, {64, 32}, {64, -60}, {40, -60}}, color = {191, 0, 0}));
  connect(pipes1.port_out, heatSupplyStorage.port_return) annotation(
    Line(points = {{0, -60}, {-110, -60}, {-110, -2}, {-120, -2}}, color = {191, 0, 0}));
  // ---------------------------------------------- Control and flow
  connect(heatSupplyStorage.port_supply, controlSystem.port[1]) annotation(
    Line(points = {{-120, 22}, {-105, 22}, {-105, 80}, {-160, 80}}, color = {191, 0, 0}));
  connect(village.m_flow_request, pump.m_flow_set) annotation(
    Line(points = {{32, 53}, {32, 90}, {-90, 90}, {-90, 74}, {-82, 74}}, color = {0, 0, 127}));
  connect(controlSystem.turn_on, pump.turn_on) annotation(
    Line(points = {{-180, 102}, {-180, 110}, {-95, 110}, {-95, 66}, {-82, 66}}, color = {255, 0, 255}));
  connect(pump.m_flow, pipes.m_flow) annotation(
    Line(points = {{-59, 70}, {-50, 70}, {-50, 48}, {-60, 48}, {-60, 40}}, color = {0, 0, 127}));
  connect(pump.m_flow, pipes1.m_flow) annotation(
    Line(points = {{-59, 70}, {-50, 70}, {-50, 48}, {-30, 48}, {-30, -36}, {20, -36}, {20, -40}}, color = {0, 0, 127}));
  connect(pump.m_flow, village.m_flow) annotation(
    Line(points = {{-59, 70}, {-50, 70}, {-50, 62}, {8, 62}, {8, 56}}, color = {0, 0, 127}));
  connect(pump.m_flow, heatSupplyStorage.m_flow) annotation(
    Line(points = {{-59, 70}, {-50, 70}, {-50, 56}, {-150, 56}, {-150, 43}}, color = {0, 0, 127}));
  connect(heatSupplyStorage.districtAvailable, village.districtAvailable) annotation(
    Line(points = {{-168, -23}, {-168, -30}, {20, -30}, {20, -16}}, color = {255, 0, 255}));
  // ---------------------------------------------- Weather
  connect(weatherProfile.TGround, pipes.TGround_in) annotation(
    Line(points = {{-158, -100}, {-140, -100}, {-140, -10}, {-60, -10}, {-60, 0}}, color = {0, 0, 127}));
  connect(weatherProfile.TGround, pipes1.TGround_in) annotation(
    Line(points = {{-158, -100}, {20, -100}, {20, -80}}, color = {0, 0, 127}));
  connect(weatherProfile.TOutdoor, village.TOut) annotation(
    Line(points = {{-158, -70}, {-22, -70}, {-22, 20}, {-16, 20}}, color = {0, 0, 127}));
  connect(weatherProfile.solarGain, village.GHI) annotation(
    Line(points = {{-158, -80}, {-20, -80}, {-20, 8}, {-16, 8}}, color = {0, 0, 127}));
  connect(weatherProfile.windSpeed, village.windSpeed) annotation(
    Line(points = {{-158, -90}, {-18, -90}, {-18, -4}, {-16, -4}}, color = {0, 0, 127}));
  // ---------------------------------------------- Supply-return interaction
  supplyTemperature = pipes.Tin;
  returnTemperature = pipes1.Tin;
  if includeInteraction then
    connect(returnTemperature, pipes.TNeighbour_in);
    connect(supplyTemperature, pipes1.TNeighbour_in);
  end if;
  // ---------------------------------------------- Energy meters
  der(EPlant) = heatSupplyStorage.Q_delivered;
  der(EVillage) = village.QDelivered;
  der(EPipeLosses) = pipes.Heat_Loss_Total + pipes1.Heat_Loss_Total;
  der(EFuel) = heatSupplyStorage.Q_fuel;
  der(EElectricity) = heatSupplyStorage.P_el;
  der(ERejected) = heatSupplyStorage.Q_rejected;
  efficiency = (EElectricity + EVillage)/max(EFuel, 1);
  annotation(
    Diagram(coordinateSystem(extent = {{-210, -110}, {80, 120}})),
    experiment(StartTime = 0, StopTime = 604800, Interval = 300, Tolerance = 1e-6),
    Documentation(info = "<html>
<p>Complete district: <code>heatSupplyStorage</code> (combined cycle + tank + tower)
-&gt; <code>pipes</code> -&gt; <code>village</code> (200 houses) -&gt; <code>pipes1</code>
-&gt; back to the plant.</p>
<p>Check: <code>EPlant = EVillage + EPipeLosses</code>. Comfort: <code>village.TInMin</code>,
<code>village.TInMax</code>. Efficiency: <code>efficiency</code>.</p>
</html>"));
end CompleteDistrict;
