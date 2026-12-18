model CompleteDistrict
  Pipes pipes(Pipes_lenght = 1000, Internal_diameter = 0.3127, External_diameter = 0.3239, Burial_Depth = 1.0, Distance_pipes = 1)  annotation(
    Placement(transformation(origin = {-70, -8}, extent = {{-30, -32}, {30, 32}})));
  WeatherProfile weatherProfile annotation(
    Placement(transformation(origin = {-332, -88}, extent = {{-32, -32}, {32, 32}})));
  ControlSystem controlSystem(n = 2, T_min(displayUnit = "K"), T_max(displayUnit = "K"))  annotation(
    Placement(transformation(origin = {-319, 72}, extent = {{-37, -32}, {37, 32}})));
  PumpModel pumpModel annotation(
    Placement(transformation(origin = {-114, 143}, extent = {{-40, -37}, {40, 37}})));
  CicleGas2.HeatSupplyStorage heatSupplyStorage annotation(
    Placement(transformation(origin = {-554, -196}, extent = {{-60, -60}, {60, 60}})));
  HeatPortScaler heatPortScaler(k = 1/2000)  annotation(
    Placement(transformation(origin = {-380, -8}, extent = {{-38, -38}, {38, 38}})));
  HeatPortScaler heatPortScaler1(k = 2000)  annotation(
    Placement(transformation(origin = {-358, -326}, extent = {{-40, -40}, {40, 40}})));
  Pipes pipes1(Pipes_lenght = 1000, Internal_diameter = 0.3127, External_diameter = 0.3239, Distance_pipes = 1)  annotation(
    Placement(transformation(origin = {262, -8}, extent = {{-30, -32}, {30, 32}})));
  SmartGridHX.HeatExchanger.HeatExchanger heatExchanger annotation(
    Placement(transformation(origin = {121, -11}, extent = {{-41, -41}, {41, 41}})));
  SmartGridHX.Demand.Building building(thermostatBand = 0.5)  annotation(
    Placement(transformation(origin = {-119, -267}, extent = {{-45, -45}, {45, 45}})));
  SmartGridHX.HeatExchanger.HXController hXController annotation(
    Placement(transformation(origin = {62, -176}, extent = {{-42, -42}, {42, 42}})));
equation
  connect(pumpModel.m_flow, pipes.m_flow) annotation(
    Line(points = {{-70, 143}, {-70, 24}}, color = {0, 0, 127}));
  connect(pumpModel.m_flow, pipes1.m_flow) annotation(
    Line(points = {{-70, 143}, {262, 143}, {262, 24}}, color = {0, 0, 127}));
  connect(weatherProfile.TGround, pipes.TGround_in) annotation(
    Line(points = {{-297, -120}, {-70, -120}, {-70, -40}}, color = {0, 0, 127}));
  connect(weatherProfile.TGround, pipes1.TGround_in) annotation(
    Line(points = {{-297, -120}, {262, -120}, {262, -40}}, color = {0, 0, 127}));
  connect(controlSystem.port[1], pipes.port_out) annotation(
    Line(points = {{-282, 72}, {-40, 72}, {-40, -8}}, color = {191, 0, 0}));
  connect(controlSystem.port[2], pipes1.port_out) annotation(
    Line(points = {{-282, 72}, {292, 72}, {292, -8}}, color = {191, 0, 0}));
  connect(heatSupplyStorage.port_supply, heatPortScaler.port_a) annotation(
    Line(points = {{-494, -172}, {-418, -172}, {-418, -8}}, color = {191, 0, 0}));
  connect(pumpModel.m_flow, heatSupplyStorage.m_flow) annotation(
    Line(points = {{-70, 143}, {-70, 192}, {-554, 192}, {-554, -130}}, color = {0, 0, 127}));
  connect(heatPortScaler.port_b, pipes.port_in) annotation(
    Line(points = {{-342, -8}, {-100, -8}}, color = {191, 0, 0}));
  connect(pumpModel.m_flow, heatExchanger.m_flowPrimary) annotation(
    Line(points = {{-70, 143}, {96, 143}, {96, 34}}, color = {0, 0, 127}));
  connect(pipes.port_out, heatExchanger.primary_in) annotation(
    Line(points = {{-40, -8}, {80, -8}, {80, 5}}, color = {191, 0, 0}));
  connect(heatExchanger.primary_out, pipes1.port_in) annotation(
    Line(points = {{162, 5}, {232, 5}, {232, -8}}, color = {191, 0, 0}));
  connect(heatExchanger.secondary, building.fluid) annotation(
    Line(points = {{162, -27}, {174, -27}, {174, -267}, {-60.5, -267}}, color = {191, 0, 0}));
  connect(hXController.enable, heatExchanger.enable) annotation(
    Line(points = {{108, -176}, {118, -176}, {118, -72}, {117, -72}, {117, -52}}, color = {255, 0, 255}));
  connect(weatherProfile.windSpeed, building.windSpeed) annotation(
    Line(points = {{-296, -104}, {-280, -104}, {-280, -289.5}, {-182, -289.5}}, color = {0, 0, 127}));
  connect(weatherProfile.solarGain, building.GHI) annotation(
    Line(points = {{-296, -88}, {-264, -88}, {-264, -262.5}, {-182, -262.5}}, color = {0, 0, 127}));
  connect(weatherProfile.TOutdoor, building.TOut) annotation(
    Line(points = {{-296, -72}, {-242, -72}, {-242, -240}, {-182, -240}, {-182, -235.5}}, color = {0, 0, 127}));
  connect(heatExchanger.TPrimarySupply, hXController.TDistrictSupply) annotation(
    Line(points = {{116, 30}, {116, 48}, {-12, 48}, {-12, -168}, {12, -168}}, color = {0, 0, 127}));
  connect(hXController.heatRequest, building.heatRequest) annotation(
    Line(points = {{12, -151}, {-48, -151}, {-48, -303}, {-69.5, -303}}, color = {255, 0, 255}));
  connect(hXController.THouseReturn, heatExchanger.TSecondaryReturn) annotation(
    Line(points = {{12, -184}, {-26, -184}, {-26, -52}, {108, -52}}, color = {0, 0, 127}));
  connect(heatSupplyStorage.districtAvailable, hXController.districtAvailable) annotation(
    Line(points = {{-590, -262}, {-590, -418}, {12, -418}, {12, -193}}, color = {255, 0, 255}));
  connect(pipes1.port_out, heatPortScaler1.port_a) annotation(
    Line(points = {{292, -8}, {332, -8}, {332, -382}, {-416, -382}, {-416, -326}, {-398, -326}}, color = {191, 0, 0}));
  connect(controlSystem.turn_on, pumpModel.turn_on) annotation(
    Line(points = {{-318, 108}, {-320, 108}, {-320, 143}, {-158, 143}}, color = {255, 0, 255}));
  connect(heatPortScaler1.port_b, heatSupplyStorage.port_return) annotation(
    Line(points = {{-318, -326}, {-294, -326}, {-294, -230}, {-494, -230}, {-494, -220}}, color = {191, 0, 0}));
end CompleteDistrict;
