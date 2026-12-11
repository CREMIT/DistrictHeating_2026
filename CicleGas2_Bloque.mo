package CicleGas2 "Heat Supply + Storage (MUEER UPC) - BLOQUE ÚNICO para conectar: usar CicleGas2.HeatSupplyStorage"
  extends Modelica.Icons.Package;
  // ======================================================================
  //  CÓMO USARLO (resto de grupos)
  //    Arrastrar CicleGas2.HeatSupplyStorage al modelo y conectar:
  //      port_supply -> pipeSupply.port_in    (impulsión, el bloque fija T)
  //      port_return <- pipeReturn.port_out   (retorno, el bloque lee T)
  //      m_flow      <- PumpModel.m_flow      (0 = sin caudal ni calor)
  //    Ejemplo: CicleGas2.Ejemplos.Test_Bloque
  //  El resto del paquete son los componentes internos del bloque.
  //  Versión bloque, 11/12/2026. No cargar a la vez que el CicleGas2.mo antiguo.
  // ======================================================================

  // ======================================================================
  //  COMPONENTES INTERNOS (no hace falta usarlos desde fuera)
  // ======================================================================
  connector GasIn "Entrada de gas (cabal, T, p)"
    input Modelica.Units.SI.MassFlowRate m_flow;
    input Modelica.Units.SI.Temperature T;
    input Modelica.Units.SI.AbsolutePressure p;
    annotation(
      Icon(graphics = {Ellipse(extent = {{-100, 100}, {100, -100}}, lineColor = {0, 128, 255}, fillColor = {0, 128, 255}, fillPattern = FillPattern.Solid)}));
  end GasIn;

  connector GasOut "Sortida de gas (cabal, T, p)"
    output Modelica.Units.SI.MassFlowRate m_flow;
    output Modelica.Units.SI.Temperature T;
    output Modelica.Units.SI.AbsolutePressure p;
    annotation(
      Icon(graphics = {Ellipse(extent = {{-100, 100}, {100, -100}}, lineColor = {0, 128, 255}, fillColor = {255, 255, 255}, fillPattern = FillPattern.Solid)}));
  end GasOut;

  connector SteamIn "Entrada del cicle de vapor (cabal, entalpia, pressió)"
    input Modelica.Units.SI.MassFlowRate m_flow;
    input Modelica.Units.SI.SpecificEnthalpy h(start = 1e6, nominal = 1e6);
    input Modelica.Units.SI.AbsolutePressure p(start = 1e6, nominal = 1e6);
    annotation(
      Icon(graphics = {Rectangle(extent = {{-100, 100}, {100, -100}}, lineColor = {128, 0, 128}, fillColor = {128, 0, 128}, fillPattern = FillPattern.Solid)}));
  end SteamIn;

  connector SteamOut "Sortida del cicle de vapor (cabal, entalpia, pressió)"
    output Modelica.Units.SI.MassFlowRate m_flow;
    output Modelica.Units.SI.SpecificEnthalpy h(start = 1e6, nominal = 1e6);
    output Modelica.Units.SI.AbsolutePressure p(start = 1e6, nominal = 1e6);
    annotation(
      Icon(graphics = {Rectangle(extent = {{-100, 100}, {100, -100}}, lineColor = {128, 0, 128}, fillColor = {255, 255, 255}, fillPattern = FillPattern.Solid)}));
  end SteamOut;

  model AirInlet "Aire ambient (estat 1)"
    parameter Modelica.Units.SI.Temperature T1 = 288.15 "Temperatura de l'aire";
    parameter Modelica.Units.SI.AbsolutePressure p1 = 1.013e5 "Pressió de l'aire";
    parameter Modelica.Units.SI.MassFlowRate m_air = 5 "Cabal d'aire (fixa la mida de la màquina)";
    GasOut outlet annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
  equation
    outlet.m_flow = m_air;
    outlet.T = T1;
    outlet.p = p1;
    annotation(
      Icon(graphics = {Rectangle(extent = {{-100, 40}, {100, -40}}, lineColor = {0, 0, 0}, fillColor = {210, 235, 255}, fillPattern = FillPattern.Solid), Text(extent = {{-100, 30}, {100, -30}}, textString = "Aire"), Text(extent = {{-150, -50}, {150, -80}}, textString = "%name", textColor = {0, 0, 255})}));
  end AirInlet;

  model Compressor "Compressor: relació de compressió + rendiment isentròpic"
    parameter Real PR = 4 "Relació de compressió p_out/p_in";
    parameter Real eta_is = 0.86 "Rendiment isentròpic";
    parameter Modelica.Units.SI.SpecificHeatCapacity cp = 1005 "cp de l'aire";
    parameter Real gamma = 1.4 "cp/cv de l'aire";
    GasIn inlet annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    GasOut outlet annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealOutput W(unit = "W") "Potència consumida" annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}}, rotation = -90, origin = {0, -110})));
    Modelica.Units.SI.Temperature T_s "Temperatura de sortida isentròpica";
  equation
    T_s = inlet.T*PR^((gamma - 1)/gamma);
    outlet.T = inlet.T + (T_s - inlet.T)/eta_is;
    outlet.p = inlet.p*PR;
    outlet.m_flow = inlet.m_flow;
    W = inlet.m_flow*cp*(outlet.T - inlet.T);
    annotation(
      Icon(graphics = {Polygon(points = {{-80, 60}, {80, 30}, {80, -30}, {-80, -60}, {-80, 60}}, lineColor = {0, 0, 0}, fillColor = {120, 150, 220}, fillPattern = FillPattern.Solid), Text(extent = {{-60, 20}, {60, -20}}, textString = "C"), Text(extent = {{-150, 100}, {150, 70}}, textString = "%name", textColor = {0, 0, 255})}));
  end Compressor;

  model Intercooler "Interrefrigerador: refreda l'aire entre compressors (eficàcia)"
    parameter Real eps = 0.8 "Eficàcia de l'intercanviador";
    parameter Modelica.Units.SI.Temperature T_cw = 293.15 "Temperatura de l'aigua de refrigeració";
    parameter Real dp_rel = 0.02 "Pèrdua de pressió relativa";
    parameter Modelica.Units.SI.SpecificHeatCapacity cp = 1005 "cp de l'aire";
    GasIn inlet annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    GasOut outlet annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealOutput Q(unit = "W") "Calor treta a l'aire (a l'aigua de refrigeració)" annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}}, rotation = -90, origin = {0, -110})));
  equation
    outlet.T = inlet.T - eps*(inlet.T - T_cw);
    outlet.p = inlet.p*(1 - dp_rel);
    outlet.m_flow = inlet.m_flow;
    Q = inlet.m_flow*cp*(inlet.T - outlet.T);
    annotation(
      Icon(graphics = {Rectangle(extent = {{-70, 50}, {70, -50}}, lineColor = {0, 0, 0}, fillColor = {220, 220, 220}, fillPattern = FillPattern.Solid), Line(points = {{-60, 0}, {-40, 30}, {-20, -30}, {0, 30}, {20, -30}, {40, 30}, {60, 0}}, color = {0, 0, 0}, thickness = 0.5), Text(extent = {{-150, 90}, {150, 60}}, textString = "%name", textColor = {0, 0, 255})}));
  end Intercooler;

  model CombustionChamber "Cambra de combustió: calor del gas natural"
    parameter Modelica.Units.SI.SpecificEnergy PCI = 48e6 "Poder calorífic inferior del gas natural";
    parameter Real eta_cc = 0.99 "Rendiment de combustió";
    parameter Real dp_rel = 0.04 "Pèrdua de pressió relativa";
    parameter Modelica.Units.SI.SpecificHeatCapacity cp_g = 1150 "cp dels gasos";
    GasIn inlet annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    GasOut outlet annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealInput m_fuel(unit = "kg/s") "Cabal de gas natural" annotation(
      Placement(transformation(extent = {{-20, -20}, {20, 20}}, rotation = -90, origin = {0, 120})));
    Modelica.Blocks.Interfaces.RealOutput Q_fuel(unit = "W") "Potència del combustible (PCI)" annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}}, rotation = -90, origin = {0, -110})));
  equation
    Q_fuel = max(m_fuel, 0)*PCI;
    outlet.m_flow = inlet.m_flow + max(m_fuel, 0);
    outlet.T = inlet.T + eta_cc*Q_fuel/(max(outlet.m_flow, 1e-3)*cp_g);
    outlet.p = inlet.p*(1 - dp_rel);
    annotation(
      Icon(graphics = {Rectangle(extent = {{-80, 50}, {80, -50}}, lineColor = {0, 0, 0}, fillColor = {255, 170, 120}, fillPattern = FillPattern.Solid, radius = 25), Polygon(points = {{0, 35}, {20, 0}, {10, -30}, {-10, -30}, {-20, 0}, {0, 35}}, lineColor = {200, 60, 0}, fillColor = {255, 90, 0}, fillPattern = FillPattern.Solid), Text(extent = {{-150, -60}, {150, -90}}, textString = "%name", textColor = {0, 0, 255})}));
  end CombustionChamber;

  model Turbine "Turbina de gas: expansió fins a la pressió d'escapament + rendiment isentròpic"
    parameter Modelica.Units.SI.AbsolutePressure p_out = 1.05e5 "Pressió d'escapament (atm + pèrdua HRSG/economitzador)";
    parameter Real eta_is = 0.89 "Rendiment isentròpic";
    parameter Modelica.Units.SI.SpecificHeatCapacity cp_g = 1150 "cp dels gasos";
    parameter Real gamma_g = 1.33 "cp/cv dels gasos";
    GasIn inlet annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    GasOut outlet annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealOutput W(unit = "W") "Potència produïda" annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}}, rotation = -90, origin = {0, -110})));
    Modelica.Units.SI.Temperature T_s "Temperatura de sortida isentròpica";
  equation
    T_s = inlet.T*(p_out/inlet.p)^((gamma_g - 1)/gamma_g);
    outlet.T = inlet.T - eta_is*(inlet.T - T_s);
    outlet.p = p_out;
    outlet.m_flow = inlet.m_flow;
    W = inlet.m_flow*cp_g*(inlet.T - outlet.T);
    assert(inlet.p > p_out, "La pressió d'entrada a la turbina ha de ser més gran que la d'escapament");
    annotation(
      Icon(graphics = {Polygon(fillColor = {240, 140, 130}, fillPattern = FillPattern.Solid, points = {{-80, 30}, {80, 60}, {80, -60}, {-80, -30}, {-80, 30}}), Text(extent = {{-60, 20}, {60, -20}}, textString = "T"), Text(textColor = {0, 0, 255}, extent = {{-150, 100}, {150, 70}}, textString = "%name")}));
  end Turbine;

  model HeatRecovery "Economitzador (Intercanviador 2): gasos d'escapament -> aigua de la xarxa (eficàcia)"
    replaceable package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater constrainedby Modelica.Media.Interfaces.PartialMedium "Aigua" annotation(
       choicesAllMatching = true);
    parameter Real eps = 0.85 "Eficàcia del recuperador";
    parameter Modelica.Units.SI.SpecificHeatCapacity cp_g = 1150 "cp dels gasos";
    parameter Modelica.Units.SI.Temperature T_stack_min = 363.15 "T mínima a la xemeneia (90 °C)";
    parameter Modelica.Units.SI.Length length = 5 "Longitud del tub d'aigua";
    parameter Modelica.Units.SI.Diameter diameter = 0.1 "Diàmetre del tub d'aigua (0,1 m per a ~12 kg/s)";
    GasIn gasIn "Gasos d'escapament (estat 6)" annotation(
      Placement(transformation(extent = {{-10, 90}, {10, 110}})));
    GasOut gasOut "Cap a la xemeneia (estat 7)" annotation(
      Placement(transformation(extent = {{-10, -110}, {10, -90}})));
    Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium) "Entrada d'aigua freda" annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium) "Sortida d'aigua calenta" annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealOutput Q(unit = "W") "Calor recuperada" annotation(
      Placement(transformation(extent = {{100, -70}, {120, -50}})));
    Modelica.Fluid.Pipes.DynamicPipe waterSide(redeclare package Medium = Medium, length = length, diameter = diameter, nNodes = 2, modelStructure = Modelica.Fluid.Types.ModelStructure.a_v_b, use_HeatTransfer = true, momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState) annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}})));
    Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow heat[2](each alpha = 0) "Calor repartida entre els 2 nodes del tub (v2: substitueix el ThermalCollector)" annotation(
      Placement(transformation(extent = {{-40, 50}, {-20, 70}})));
    Modelica.Units.SI.Temperature T_w_in "Temperatura de l'aigua d'entrada";
    Modelica.Units.SI.ThermalConductance C_g "Capacitat calorífica dels gasos";
    Modelica.Units.SI.ThermalConductance C_w "Capacitat calorífica de l'aigua";
  equation
    T_w_in = Medium.temperature(Medium.setState_phX(port_a.p, inStream(port_a.h_outflow)));
    C_g = gasIn.m_flow*cp_g;
    C_w = max(port_a.m_flow, 0)*Medium.specificHeatCapacityCp(Medium.setState_phX(port_a.p, inStream(port_a.h_outflow)));
// eficàcia, sense refredar els gasos per sota de T_stack_min
    Q = min(eps*min(C_g, C_w)*max(gasIn.T - T_w_in, 0), C_g*max(gasIn.T - T_stack_min, 0));
    gasOut.m_flow = gasIn.m_flow;
    gasOut.p = gasIn.p;
    gasOut.T = gasIn.T - Q/max(C_g, 1e-3);
    heat.Q_flow = fill(Q/2, 2);
    connect(heat.port, waterSide.heatPorts);
    connect(port_a, waterSide.port_a);
    connect(waterSide.port_b, port_b);
    annotation(
      Icon(graphics = {Rectangle(extent = {{-80, 60}, {80, -60}}, lineColor = {0, 0, 0}, fillColor = {255, 200, 150}, fillPattern = FillPattern.Solid, radius = 10), Line(points = {{-70, 20}, {-50, 40}, {-30, 0}, {-10, 40}, {10, 0}, {30, 40}, {50, 0}, {70, 20}}, color = {200, 30, 30}, thickness = 0.5), Line(points = {{-70, -20}, {-50, 0}, {-30, -40}, {-10, 0}, {10, -40}, {30, 0}, {50, -40}, {70, -20}}, color = {0, 90, 200}, thickness = 0.5), Text(extent = {{-150, -70}, {150, -100}}, textString = "%name", textColor = {0, 0, 255})}));
  end HeatRecovery;

  model Chimney "Xemeneia: mostra l'estat 7"
    GasIn inlet annotation(
      Placement(transformation(extent = {{-10, 90}, {10, 110}})));
    Modelica.Units.SI.Temperature T7 = inlet.T "Temperatura a la xemeneia";
    Modelica.Units.SI.AbsolutePressure p7 = inlet.p "Pressió a la xemeneia";
    annotation(
      Icon(graphics = {Polygon(points = {{-30, 90}, {30, 90}, {50, -90}, {-50, -90}, {-30, 90}}, lineColor = {0, 0, 0}, fillColor = {180, 180, 180}, fillPattern = FillPattern.Solid), Text(extent = {{-150, -95}, {150, -125}}, textString = "%name", textColor = {0, 0, 255})}));
  end Chimney;

  model SteamGenerator "Caldera de recuperació (HRSG) d'un nivell: economitzador + evaporador + sobreescalfador"
    package Steam = Modelica.Media.Water.StandardWater;
    parameter Modelica.Units.SI.AbsolutePressure p_steam = 20e5 "Pressió del vapor viu";
    parameter Modelica.Units.SI.Temperature T_steam = 723.15 "Temperatura del vapor viu (450 °C)";
    parameter Modelica.Units.SI.TemperatureDifference dT_pinch = 10 "Pinch point (gasos - saturació)";
    parameter Modelica.Units.SI.SpecificHeatCapacity cp_g = 1150 "cp dels gasos";
    GasIn gasIn "Gasos de la turbina de gas" annotation(
      Placement(transformation(extent = {{-10, 90}, {10, 110}})));
    GasOut gasOut "Gasos cap a l'economitzador de xarxa" annotation(
      Placement(transformation(extent = {{-10, -110}, {10, -90}})));
    SteamOut steamOut "Vapor viu cap a la turbina" annotation(
      Placement(transformation(extent = {{90, 30}, {110, 50}})));
    SteamIn feedIn "Aigua d'alimentació (de la bomba)" annotation(
      Placement(transformation(extent = {{90, -50}, {110, -30}})));
    Modelica.Blocks.Interfaces.RealOutput Q(unit = "W") "Calor total passada al vapor (P_q1)" annotation(
      Placement(transformation(extent = {{-100, -10}, {-120, 10}})));
    Modelica.Units.SI.Temperature T_sat "Temperatura de saturació";
    Modelica.Units.SI.SpecificEnthalpy h_l "Entalpia de líquid saturat";
    Modelica.Units.SI.SpecificEnthalpy h_v "Entalpia del vapor viu";
    Modelica.Units.SI.Temperature T_g_pinch "Temperatura dels gasos al pinch";
    Modelica.Units.SI.HeatFlowRate Q_shev "Calor al sobreescalfador + evaporador";
    Modelica.Units.SI.HeatFlowRate Q_eco "Calor a l'economitzador de la caldera";
    Modelica.Units.SI.MassFlowRate m_steam "Cabal de vapor produït";
    Modelica.Units.SI.ThermalConductance C_g "Capacitat calorífica dels gasos";
  equation
    T_sat = Steam.saturationTemperature(p_steam);
    h_l = Steam.bubbleEnthalpy(Steam.setSat_p(p_steam));
    h_v = Steam.specificEnthalpy_pT(p_steam, T_steam);
    C_g = gasIn.m_flow*cp_g;
// el cabal de vapor el fixa el pinch: els gasos no poden baixar de T_sat + pinch a l'evaporador
    T_g_pinch = T_sat + dT_pinch;
    Q_shev = C_g*max(gasIn.T - T_g_pinch, 0);
    m_steam = Q_shev/(h_v - h_l);
    Q_eco = m_steam*max(h_l - feedIn.h, 0);
    Q = Q_shev + Q_eco;
    gasOut.m_flow = gasIn.m_flow;
    gasOut.p = gasIn.p;
    gasOut.T = gasIn.T - Q/max(C_g, 1e-3);
    steamOut.m_flow = m_steam;
    steamOut.h = h_v;
    steamOut.p = p_steam;
    assert(gasIn.T > T_steam + 20, "HRSG: els gasos d'entrada no són prou calents per al vapor viu demanat", AssertionLevel.warning);
    annotation(
      Icon(graphics = {Rectangle(extent = {{-60, 90}, {60, -90}}, lineColor = {0, 0, 0}, fillColor = {255, 220, 180}, fillPattern = FillPattern.Solid), Line(points = {{-40, 60}, {40, 60}, {-40, 30}, {40, 30}, {-40, 0}, {40, 0}, {-40, -30}, {40, -30}, {-40, -60}, {40, -60}}, color = {128, 0, 128}, thickness = 0.5), Text(extent = {{-150, -95}, {150, -125}}, textString = "%name", textColor = {0, 0, 255})}));
  end SteamGenerator;

  model SteamTurbine "Turbina de vapor de contrapressió: expansió fins a la pressió de condensació"
    package Steam = Modelica.Media.Water.StandardWater;
    parameter Real eta_is = 0.80 "Rendiment isentròpic";
    parameter Modelica.Units.SI.Temperature T_cond = 373.15 "Temperatura de condensació = T impulsió + LTD (100 °C)";
    SteamIn inlet annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    SteamOut outlet annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealOutput W(unit = "W") "Potència produïda" annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}}, rotation = -90, origin = {0, -110})));
    Modelica.Units.SI.AbsolutePressure p_cond "Contrapressió";
    Modelica.Units.SI.SpecificEntropy s_in "Entropia a l'entrada";
    Modelica.Units.SI.SpecificEnthalpy h_out_s(start = 2.6e6) "Entalpia de sortida isentròpica";
  equation
    p_cond = Steam.saturationPressure(T_cond);
    s_in = Steam.specificEntropy(Steam.setState_ph(inlet.p, inlet.h));
    h_out_s = Steam.specificEnthalpy_ps(p_cond, s_in);
    outlet.h = inlet.h - eta_is*(inlet.h - h_out_s);
    outlet.p = p_cond;
    outlet.m_flow = inlet.m_flow;
    W = inlet.m_flow*(inlet.h - outlet.h);
    annotation(
      Icon(graphics = {Polygon(fillColor = {200, 160, 220}, fillPattern = FillPattern.Solid, points = {{-80, 30}, {80, 60}, {80, -60}, {-80, -30}, {-80, 30}}), Text(extent = {{-60, 20}, {60, -20}}, textString = "TV"), Text(textColor = {0, 0, 255}, extent = {{-150, 100}, {150, 70}}, textString = "%name")}));
  end SteamTurbine;

  model CondenserDH "Condensador: el vapor condensa i escalfa l'aigua de la xarxa (P_q3)"
    package Steam = Modelica.Media.Water.StandardWater;
    replaceable package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater constrainedby Modelica.Media.Interfaces.PartialMedium "Aigua de la xarxa" annotation(
       choicesAllMatching = true);
    parameter Modelica.Units.SI.TemperatureDifference dT_sub = 2 "Subrefredament del condensat";
    parameter Modelica.Units.SI.Length length = 5 "Longitud del tub d'aigua";
    parameter Modelica.Units.SI.Diameter diameter = 0.1 "Diàmetre del tub d'aigua";
    SteamIn inlet "Vapor de la turbina" annotation(
      Placement(transformation(extent = {{-10, 90}, {10, 110}})));
    SteamOut outlet "Condensat cap a la bomba" annotation(
      Placement(transformation(extent = {{-10, -110}, {10, -90}})));
    Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium) "Entrada d'aigua de la xarxa" annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium) "Sortida d'aigua calenta" annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealOutput Q(unit = "W") "Calor cedida a la xarxa" annotation(
      Placement(transformation(extent = {{100, -70}, {120, -50}})));
    Modelica.Fluid.Pipes.DynamicPipe waterSide(redeclare package Medium = Medium, length = length, diameter = diameter, nNodes = 2, modelStructure = Modelica.Fluid.Types.ModelStructure.a_v_b, use_HeatTransfer = true, momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState) annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}})));
    Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow heat[2](each alpha = 0) "Calor repartida entre els 2 nodes del tub (v2: substitueix el ThermalCollector)" annotation(
      Placement(transformation(extent = {{-40, 50}, {-20, 70}})));
    Modelica.Units.SI.Temperature T_cond "Temperatura de condensació";
    Modelica.Units.SI.Temperature T_w_out "Temperatura de sortida de l'aigua";
  equation
    T_cond = Steam.saturationTemperature(inlet.p);
    outlet.h = Steam.specificEnthalpy_pT(inlet.p, T_cond - dT_sub);
    outlet.p = inlet.p;
    outlet.m_flow = inlet.m_flow;
    Q = inlet.m_flow*max(inlet.h - outlet.h, 0);
    heat.Q_flow = fill(Q/2, 2);
    T_w_out = Medium.temperature(Medium.setState_phX(port_b.p, port_b.h_outflow));
    assert(T_w_out < T_cond, "Condensador: l'aigua surt més calenta que el vapor que condensa (cal més cabal o més T_cond)", AssertionLevel.warning);
    connect(heat.port, waterSide.heatPorts);
    connect(port_a, waterSide.port_a);
    connect(waterSide.port_b, port_b);
    annotation(
      Icon(graphics = {Rectangle(extent = {{-80, 80}, {80, -80}}, lineColor = {0, 0, 0}, fillColor = {230, 210, 240}, fillPattern = FillPattern.Solid, radius = 10), Line(points = {{-80, 0}, {-50, 0}, {-40, 30}, {-20, -30}, {0, 30}, {20, -30}, {40, 30}, {50, 0}, {80, 0}}, color = {0, 90, 200}, thickness = 0.5), Text(extent = {{-150, -85}, {150, -115}}, textString = "%name", textColor = {0, 0, 255})}));
  end CondenserDH;

  model FeedPump "Bomba d'alimentació: torna el condensat a la pressió de la caldera"
    package Steam = Modelica.Media.Water.StandardWater;
    parameter Modelica.Units.SI.AbsolutePressure p_out = 20e5 "Pressió de sortida (= pressió de la caldera)";
    parameter Real eta = 0.75 "Rendiment de la bomba";
    SteamIn inlet annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    SteamOut outlet annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealOutput W(unit = "W") "Potència consumida" annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}}, rotation = -90, origin = {0, -110})));
    Modelica.Units.SI.Density rho "Densitat del condensat";
  equation
    rho = Steam.density(Steam.setState_ph(inlet.p, inlet.h));
    outlet.h = inlet.h + (p_out - inlet.p)/(rho*eta);
    outlet.p = p_out;
    outlet.m_flow = inlet.m_flow;
    W = inlet.m_flow*(outlet.h - inlet.h);
    annotation(
      Icon(graphics = {Ellipse(extent = {{-60, 60}, {60, -60}}, lineColor = {0, 0, 0}, fillColor = {200, 160, 220}, fillPattern = FillPattern.Solid), Polygon(points = {{-30, 40}, {50, 0}, {-30, -40}, {-30, 40}}, lineColor = {0, 0, 0}, fillColor = {255, 255, 255}, fillPattern = FillPattern.Solid), Text(extent = {{-150, 100}, {150, 70}}, textString = "%name", textColor = {0, 0, 255})}));
  end FeedPump;

  model GeneratorCC "Generador del cicle combinat: P_el = η_gen·(η_mec·(W_TG + W_TV) − W_C1 − W_C2) − W_bomba"
    parameter Real eta_mech = 0.99 "Rendiment mecànic dels eixos";
    parameter Real eta_gen = 0.98 "Rendiment dels alternadors";
    parameter Real eta_motor = 0.95 "Rendiment del motor de la bomba d'alimentació";
    Modelica.Blocks.Interfaces.RealInput W_turb(unit = "W") "Turbina de gas" annotation(
      Placement(transformation(extent = {{-140, 60}, {-100, 100}})));
    Modelica.Blocks.Interfaces.RealInput W_comp1(unit = "W") "Compressor 1" annotation(
      Placement(transformation(extent = {{-140, 20}, {-100, 60}})));
    Modelica.Blocks.Interfaces.RealInput W_comp2(unit = "W") "Compressor 2" annotation(
      Placement(transformation(extent = {{-140, -20}, {-100, 20}})));
    Modelica.Blocks.Interfaces.RealInput W_st(unit = "W") "Turbina de vapor" annotation(
      Placement(transformation(extent = {{-140, -60}, {-100, -20}})));
    Modelica.Blocks.Interfaces.RealInput W_pump(unit = "W") "Bomba d'alimentació" annotation(
      Placement(transformation(extent = {{-140, -100}, {-100, -60}})));
    Modelica.Blocks.Interfaces.RealOutput P_el(unit = "W") "Electricitat neta venuda (P_e1 + P_e2)" annotation(
      Placement(transformation(extent = {{100, -10}, {120, 10}})));
    Modelica.Units.SI.Power P_el_GT "Electricitat de la turbina de gas (P_e1)";
    Modelica.Units.SI.Power P_el_ST "Electricitat de la turbina de vapor (P_e2)";
  equation
    P_el_GT = eta_gen*(eta_mech*W_turb - W_comp1 - W_comp2);
    P_el_ST = eta_gen*eta_mech*W_st;
    P_el = P_el_GT + P_el_ST - W_pump/eta_motor;
    annotation(
      Icon(graphics = {Ellipse(extent = {{-60, 60}, {60, -60}}, lineColor = {0, 0, 0}, fillColor = {230, 230, 230}, fillPattern = FillPattern.Solid), Text(extent = {{-40, 30}, {40, -30}}, textString = "G"), Text(extent = {{-150, 100}, {150, 70}}, textString = "%name", textColor = {0, 0, 255})}));
  end GeneratorCC;

  model StratifiedTank "Dipòsit estratificat: tub vertical de gran diàmetre dividit en capes + pèrdues U·A"
    replaceable package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater constrainedby Modelica.Media.Interfaces.PartialMedium "Aigua" annotation(
       choicesAllMatching = true);
    parameter Modelica.Units.SI.Volume V = 200 "Volum";
    parameter Modelica.Units.SI.Height H = 12 "Alçada";
    parameter Modelica.Units.SI.Diameter D = sqrt(4*V/(Modelica.Constants.pi*H)) "Diàmetre";
    parameter Integer nSeg = 10 "Nombre de capes";
    parameter Modelica.Units.SI.CoefficientOfHeatTransfer U = 0.3 "Coeficient de pèrdues de l'aïllament";
    parameter Modelica.Units.SI.Temperature T_max = 363.15 "T del dipòsit ple (90 °C)";
    parameter Modelica.Units.SI.Temperature T_min = 323.15 "T del dipòsit buit (50 °C)";
    parameter Modelica.Units.SI.Temperature T_start = 343.15 "T inicial uniforme (70 °C)";
    parameter Modelica.Units.SI.Temperature T_amb = 288.15 "T ambient al voltant del dipòsit";
    parameter Modelica.Units.SI.AbsolutePressure p_bot_start = 3e5 "Pressió inicial a baix";
    Modelica.Fluid.Interfaces.FluidPort_a port_top(redeclare package Medium = Medium) "Connexió de dalt (calenta)" annotation(
      Placement(transformation(extent = {{-10, 90}, {10, 110}})));
    Modelica.Fluid.Interfaces.FluidPort_b port_bot(redeclare package Medium = Medium) "Connexió de baix (freda)" annotation(
      Placement(transformation(extent = {{-10, -110}, {10, -90}})));
    Modelica.Blocks.Interfaces.RealOutput SOC "Estat de càrrega (0 buit - 1 ple)" annotation(
      Placement(transformation(extent = {{100, 30}, {120, 50}})));
    Modelica.Blocks.Interfaces.RealOutput T_bot(unit = "K") "Termòmetre de la capa de baix" annotation(
      Placement(transformation(extent = {{100, -50}, {120, -30}})));
    Modelica.Fluid.Pipes.DynamicPipe tank(redeclare package Medium = Medium, length = H, diameter = D, height_ab = -H, nNodes = nSeg, modelStructure = Modelica.Fluid.Types.ModelStructure.av_vb, use_HeatTransfer = true, momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState, T_start = T_start, p_a_start = p_bot_start - 1000*9.81*H, p_b_start = p_bot_start, redeclare model FlowModel = Modelica.Fluid.Pipes.BaseClasses.FlowModels.NominalLaminarFlow(dp_nominal = 10, m_flow_nominal = 10)) "v3: rozamiento lineal (despreciable en D ≈ 4,6 m) para que la inversión de flujo carga/descarga sea robusta" annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Thermal.HeatTransfer.Components.ThermalConductor loss[nSeg](each G = U*Modelica.Constants.pi*D*H/nSeg) "Pèrdues de cada capa" annotation(
      Placement(transformation(extent = {{20, -10}, {40, 10}})));
    Modelica.Thermal.HeatTransfer.Sources.FixedTemperature ambient[nSeg](each T = T_amb) annotation(
      Placement(transformation(extent = {{80, -10}, {60, 10}})));
    Modelica.Units.SI.Temperature T_layers[nSeg] "Temperatura de cada capa (1 = dalt)";
    Modelica.Units.SI.Temperature T_top "Temperatura de la capa de dalt";
    Modelica.Units.SI.HeatFlowRate Q_loss "Pèrdues totals a l'ambient";
    Modelica.Units.SI.Energy E_stored "Energia útil emmagatzemada (sobre T_min)";
    Modelica.Units.SI.Energy E_capacity "Capacidad útil entre T_min y T_max";
    Modelica.Units.SI.Energy E_useful "Energía útil acotada por capa entre T_min y T_max";
    Modelica.Units.SI.HeatFlowRate P_useful "dE_useful/dt calculado con der(T) de cada capa (evita derivar el sistema hidráulico)";
  equation
    T_layers = tank.mediums.T;
    E_capacity = sum(tank.ms[i]*Medium.specificHeatCapacityCp(tank.mediums[i].state)*(T_max - T_min) for i in 1:nSeg);
    E_useful = sum(tank.ms[i]*Medium.specificHeatCapacityCp(tank.mediums[i].state)*min(max(T_layers[i] - T_min, 0), T_max - T_min) for i in 1:nSeg);
    P_useful = sum(tank.ms[i]*Medium.specificHeatCapacityCp(tank.mediums[i].state)*(if noEvent(T_layers[i] > T_min and T_layers[i] < T_max) then der(T_layers[i]) else 0) for i in 1:nSeg);
    T_top = T_layers[1];
    T_bot = T_layers[nSeg];
    E_stored = sum(tank.ms[i]*Medium.specificHeatCapacityCp(tank.mediums[i].state)*(T_layers[i] - T_min) for i in 1:nSeg);
    SOC = sum(T_layers[i] - T_min for i in 1:nSeg)/(nSeg*(T_max - T_min));
    Q_loss = sum(loss.Q_flow);
    connect(port_top, tank.port_a);
    connect(tank.port_b, port_bot);
    connect(tank.heatPorts, loss.port_a);
    connect(loss.port_b, ambient.port);
    annotation(
      Icon(graphics = {Rectangle(extent = {{-50, 90}, {50, -90}}, lineColor = {0, 0, 0}, fillColor = {0, 118, 207}, fillPattern = FillPattern.VerticalCylinder, radius = 20), Rectangle(extent = {{-50, 90}, {50, 20}}, lineColor = {0, 0, 0}, fillColor = {220, 60, 40}, fillPattern = FillPattern.VerticalCylinder, radius = 20), Text(extent = {{-150, -95}, {150, -125}}, textString = "%name", textColor = {0, 0, 255})}));
  end StratifiedTank;

  model IdealPump "Bomba ideal: imposa el cabal (senyal), sense pèrdues"
    replaceable package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater constrainedby Modelica.Media.Interfaces.PartialMedium "Aigua" annotation(
       choicesAllMatching = true);
    Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium) annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium) annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealInput m_flow_set(unit = "kg/s") "Cabal imposat" annotation(
      Placement(transformation(extent = {{-20, -20}, {20, 20}}, rotation = -90, origin = {0, 120})));
    Modelica.Units.SI.PressureDifference dp = port_b.p - port_a.p "Salt de pressió que dona la bomba";
  equation
    port_a.m_flow = m_flow_set;
    port_a.m_flow + port_b.m_flow = 0;
    port_a.h_outflow = inStream(port_b.h_outflow);
    port_b.h_outflow = inStream(port_a.h_outflow);
    port_a.Xi_outflow = inStream(port_b.Xi_outflow);
    port_b.Xi_outflow = inStream(port_a.Xi_outflow);
    port_a.C_outflow = inStream(port_b.C_outflow);
    port_b.C_outflow = inStream(port_a.C_outflow);
    annotation(
      Icon(graphics = {Ellipse(extent = {{-60, 60}, {60, -60}}, lineColor = {0, 0, 0}, fillColor = {0, 118, 207}, fillPattern = FillPattern.Solid), Polygon(points = {{-30, 40}, {50, 0}, {-30, -40}, {-30, 40}}, lineColor = {0, 0, 0}, fillColor = {255, 255, 255}, fillPattern = FillPattern.Solid), Line(points = {{-100, 0}, {-60, 0}}, color = {0, 127, 255}), Line(points = {{60, 0}, {100, 0}}, color = {0, 127, 255}), Text(extent = {{-150, -65}, {150, -95}}, textString = "%name", textColor = {0, 0, 255})}));
  end IdealPump;

  model CoolingTower "Torre de refrigeració (aerorefrigerador sec): treu la calor que sobra quan el dipòsit és ple"
    replaceable package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater constrainedby Modelica.Media.Interfaces.PartialMedium "Aigua" annotation(
       choicesAllMatching = true);
    parameter Modelica.Units.SI.HeatFlowRate Q_max = 2.5e6 "Potència màxima de la torre";
    parameter Modelica.Units.SI.Temperature T_out_set = 328.15 "Termòstat: refreda l'aigua fins a aquesta T (55 °C)";
    parameter Modelica.Units.SI.Length length = 5 "Longitud del tub";
    parameter Modelica.Units.SI.Diameter diameter = 0.1 "Diàmetre del tub";
    Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium) "Entrada (aigua que surt de baix del dipòsit)" annotation(
      Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
    Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium) "Sortida cap a la central" annotation(
      Placement(transformation(extent = {{90, -10}, {110, 10}})));
    Modelica.Blocks.Interfaces.RealOutput Q(unit = "W") "Calor rebutjada a l'exterior" annotation(
      Placement(transformation(extent = {{100, -70}, {120, -50}})));
    Modelica.Fluid.Pipes.DynamicPipe waterSide(redeclare package Medium = Medium, length = length, diameter = diameter, nNodes = 2, modelStructure = Modelica.Fluid.Types.ModelStructure.a_v_b, use_HeatTransfer = true, momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState) annotation(
      Placement(transformation(extent = {{-10, -10}, {10, 10}})));
    Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow heat[2](each alpha = 0) "Calor repartida entre els 2 nodes del tub (v2: substitueix el ThermalCollector)" annotation(
      Placement(transformation(extent = {{-40, 50}, {-20, 70}})));
    Modelica.Units.SI.Temperature T_w_in "Termòmetre d'entrada (= aigua de baix del dipòsit)";
    Modelica.Units.SI.ThermalConductance C_w "Capacitat calorífica de l'aigua";
  equation
    T_w_in = Medium.temperature(Medium.setState_phX(port_a.p, inStream(port_a.h_outflow)));
    C_w = max(port_a.m_flow, 0)*Medium.specificHeatCapacityCp(Medium.setState_phX(port_a.p, inStream(port_a.h_outflow)));
// Control por temperatura de retorno: puede enfriar antes de que el depósito esté lleno.
    Q = min(Q_max, C_w*max(T_w_in - T_out_set, 0));
    heat.Q_flow = fill(-Q/2, 2);
    connect(heat.port, waterSide.heatPorts);
    connect(port_a, waterSide.port_a);
    connect(waterSide.port_b, port_b);
    annotation(
      Icon(graphics = {Polygon(points = {{-60, -80}, {-40, 60}, {40, 60}, {60, -80}, {-60, -80}}, lineColor = {0, 0, 0}, fillColor = {200, 200, 200}, fillPattern = FillPattern.Solid), Ellipse(extent = {{-30, 80}, {30, 50}}, lineColor = {0, 0, 0}, fillColor = {240, 240, 240}, fillPattern = FillPattern.Solid), Line(points = {{-20, 90}, {-10, 100}, {0, 90}, {10, 100}, {20, 90}}, color = {150, 150, 150}), Text(extent = {{-150, -85}, {150, -115}}, textString = "%name", textColor = {0, 0, 255})}));
  end CoolingTower;

  // ======================================================================
  //  UNIÓN CON LA RED (convención del grupo Pipes y del HX de Demand)
  // ======================================================================

  model TankDistrictPort "Une el depósito (Modelica.Fluid) con la red de HeatPorts: impulsión fija T, retorno lee T, caudal del PumpModel"
    replaceable package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater constrainedby Modelica.Media.Interfaces.PartialMedium "Agua" annotation(
       choicesAllMatching = true);
    Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium) "Toma de agua caliente (arriba del depósito)" annotation(
      Placement(transformation(extent = {{-10, 90}, {10, 110}})));
    Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium) "Retorno al fondo del depósito" annotation(
      Placement(transformation(extent = {{-10, -110}, {10, -90}})));
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_supply "Impulsión a la red (FIJA T)" annotation(
      Placement(transformation(extent = {{90, 30}, {110, 50}})));
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_return "Retorno de la red (LEE T, Q_flow = 0)" annotation(
      Placement(transformation(extent = {{90, -50}, {110, -30}})));
    Modelica.Blocks.Interfaces.RealInput m_flow_in(unit = "kg/s") "Caudal de la red (PumpModel.m_flow)" annotation(
      Placement(transformation(extent = {{-140, -20}, {-100, 20}})));
    Modelica.Units.SI.MassFlowRate m_flow "Caudal de descarga (= caudal de la red; 0 si la bomba está parada)";
    Modelica.Units.SI.SpecificEnthalpy h_in "Entalpía de impulsión";
    Modelica.Units.SI.SpecificEnthalpy h_ret "Entalpía de retorno";
    Modelica.Units.SI.Temperature T_supply "T de impulsión";
    Modelica.Units.SI.Temperature T_return "T de retorno";
    Modelica.Units.SI.HeatFlowRate Q "Calor entregado a la red";
  equation
    m_flow = max(m_flow_in, 0);
    h_in = inStream(port_a.h_outflow);
    T_supply = Medium.temperature(Medium.setState_phX(port_a.p, h_in));
    port_supply.T = T_supply;
    port_return.Q_flow = 0;
    T_return = port_return.T;
    h_ret = Medium.specificEnthalpy(Medium.setState_pTX(port_b.p, T_return, Medium.X_default));
    port_a.m_flow = m_flow;
    port_a.m_flow + port_b.m_flow = 0;
    port_b.h_outflow = h_ret;
    port_a.h_outflow = inStream(port_b.h_outflow);
    port_b.Xi_outflow = inStream(port_a.Xi_outflow);
    port_a.Xi_outflow = inStream(port_b.Xi_outflow);
    port_b.C_outflow = inStream(port_a.C_outflow);
    port_a.C_outflow = inStream(port_b.C_outflow);
    Q = m_flow*(h_in - h_ret);
    annotation(
      Icon(graphics = {Rectangle(extent = {{-80, 80}, {80, -80}}, lineColor = {0, 0, 0}, fillColor = {255, 230, 200}, fillPattern = FillPattern.Solid, radius = 10), Line(points = {{0, 80}, {0, 40}, {90, 40}}, color = {191, 0, 0}, thickness = 0.5), Line(points = {{0, -80}, {0, -40}, {90, -40}}, color = {0, 0, 255}, thickness = 0.5), Text(extent = {{-150, -85}, {150, -115}}, textString = "%name", textColor = {0, 0, 255})}));
  end TankDistrictPort;

  // ======================================================================
  //  BLOQUE PRINCIPAL: LA PIEZA QUE SE ENTREGA A LOS DEMÁS GRUPOS
  // ======================================================================

  model HeatSupplyStorage "HEAT SUPPLY + STORAGE en un bloque: ciclo combinado + depósito + torre. Salida/entrada HeatPort para Pipes"
    // ------------------------------------------------------------------
    //  CÓMO SE CONECTA (lo único que ven los demás grupos)
    //    port_supply (HeatPort, rojo)  -> pipeSupply.port_in   : el bloque FIJA la T de impulsión
    //    port_return (HeatPort, azul)  <- pipeReturn.port_out  : el bloque LEE la T de retorno (Q_flow = 0)
    //    m_flow      (RealInput)       <- PumpModel.m_flow     : caudal de la red. Si es 0, no sale agua ni calor
    //    districtAvailable (Boolean)   -> HXController.districtAvailable (opcional)
    //  Física: Q_delivered = m_flow·cp·(T_supply - T_return). Se saca agua de arriba
    //  del depósito y vuelve al fondo a T_return. La central carga el depósito por
    //  su lado (lazo interno de 12,2 kg/s con torre). Dentro hay un 'inner system'
    //  propio: los demás NO necesitan Modelica.Fluid.
    // ------------------------------------------------------------------
    package Water = Modelica.Media.Water.ConstantPropertyLiquidWater;
    // --- Potencia
    parameter Modelica.Units.SI.MassFlowRate m_air = 5 "Caudal de aire (tamaño de la máquina)" annotation(
      Dialog(group = "Potencia"));
    parameter Modelica.Units.SI.MassFlowRate m_fuel = 0.106 "Caudal de gas natural (≈ 2 MWe + 2 MW de calor)" annotation(
      Dialog(group = "Potencia"));
    parameter Modelica.Units.SI.MassFlowRate m_charge = 12.2 "Caudal interno central -> depósito" annotation(
      Dialog(group = "Potencia"));
    // --- Vapor
    parameter Modelica.Units.SI.AbsolutePressure p_steam = 20e5 "Presión del vapor vivo" annotation(
      Dialog(tab = "Ciclo de vapor"));
    parameter Modelica.Units.SI.Temperature T_steam = 723.15 "Temperatura del vapor vivo (450 °C)" annotation(
      Dialog(tab = "Ciclo de vapor"));
    parameter Modelica.Units.SI.Temperature T_cond = 373.15 "Temperatura de condensación (100 °C)" annotation(
      Dialog(tab = "Ciclo de vapor"));
    parameter Modelica.Units.SI.TemperatureDifference dT_pinch = 10 "Pinch del HRSG" annotation(
      Dialog(tab = "Ciclo de vapor"));
    // --- Depósito
    parameter Modelica.Units.SI.Volume V_tank = 200 "Volumen" annotation(
      Dialog(tab = "Depósito"));
    parameter Modelica.Units.SI.Height H_tank = 12 "Altura" annotation(
      Dialog(tab = "Depósito"));
    parameter Integer nSeg = 10 "Número de capas" annotation(
      Dialog(tab = "Depósito"));
    parameter Modelica.Units.SI.CoefficientOfHeatTransfer U_tank = 0.3 "Coeficiente de pérdidas" annotation(
      Dialog(tab = "Depósito"));
    parameter Modelica.Units.SI.Temperature T_tank_start = 343.15 "Temperatura inicial uniforme (70 °C)" annotation(
      Dialog(tab = "Depósito"));
    parameter Modelica.Units.SI.Temperature T_tank_min = 323.15 "Referencia de depósito vacío (50 °C)" annotation(
      Dialog(tab = "Depósito"));
    parameter Modelica.Units.SI.Temperature T_tank_max = 363.15 "Referencia de depósito lleno (90 °C)" annotation(
      Dialog(tab = "Depósito"));
    parameter Modelica.Units.SI.Temperature T_ambient = 288.15 "Temperatura alrededor del depósito" annotation(
      Dialog(tab = "Depósito"));
    parameter Modelica.Units.SI.AbsolutePressure p_network = 3e5 "Presión de referencia interna" annotation(
      Dialog(tab = "Depósito"));
    // --- Torre
    parameter Modelica.Units.SI.HeatFlowRate Q_tower_max = 2.5e6 "Potencia máxima de la torre" annotation(
      Dialog(tab = "Torre"));
    parameter Modelica.Units.SI.Temperature T_tower_set = 328.15 "Consigna: enfría el retorno interno hasta 55 °C" annotation(
      Dialog(tab = "Torre"));
    // --- Señal a la red
    parameter Modelica.Units.SI.Temperature T_available = 333.15 "districtAvailable = true por encima de esta T de impulsión (60 °C, como ControlSystem)" annotation(
      Dialog(tab = "Red"));
    parameter Modelica.Units.SI.TemperatureDifference dT_available = 2 "Histéresis de districtAvailable" annotation(
      Dialog(tab = "Red"));
    // ================================================================ CONECTORES
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_supply "IMPULSIÓN / SUPPLY OUT: fija T -> pipeSupply.port_in" annotation(
      Placement(transformation(extent = {{90, 30}, {110, 50}}), iconTransformation(extent = {{90, 30}, {110, 50}})));
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_return "RETORNO / RETURN IN: lee T <- pipeReturn.port_out" annotation(
      Placement(transformation(extent = {{90, -50}, {110, -30}}), iconTransformation(extent = {{90, -50}, {110, -30}})));
    Modelica.Blocks.Interfaces.RealInput m_flow(unit = "kg/s") "Caudal de la red <- PumpModel.m_flow (0 = parado)" annotation(
      Placement(transformation(origin = {0, 120}, extent = {{-20, -20}, {20, 20}}, rotation = -90), iconTransformation(origin = {0, 110}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Blocks.Interfaces.BooleanOutput districtAvailable "true = hay agua a temperatura útil (-> HXController.districtAvailable)" annotation(
      Placement(transformation(origin = {-60, -110}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Blocks.Interfaces.RealOutput T_supply(unit = "K", displayUnit = "degC") "T de impulsión" annotation(
      Placement(transformation(origin = {-30, -110}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Blocks.Interfaces.RealOutput T_return(unit = "K", displayUnit = "degC") "T de retorno" annotation(
      Placement(transformation(origin = {0, -110}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Blocks.Interfaces.RealOutput Q_delivered(unit = "W") "Calor entregado a la red" annotation(
      Placement(transformation(origin = {30, -110}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Blocks.Interfaces.RealOutput P_el(unit = "W") "Electricidad neta vendida" annotation(
      Placement(transformation(origin = {60, -110}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Blocks.Interfaces.RealOutput Q_rejected(unit = "W") "Calor tirado en la torre" annotation(
      Placement(transformation(origin = {-110, -60}, extent = {{-10, -10}, {10, 10}}, rotation = 180)));
    Modelica.Blocks.Interfaces.RealOutput SOC(unit = "1") "Estado de carga útil del depósito (0-1)" annotation(
      Placement(transformation(origin = {-110, -30}, extent = {{-10, -10}, {10, 10}}, rotation = 180)));
    // ================================================================ INTERIOR
    inner Modelica.Fluid.System system(energyDynamics = Modelica.Fluid.Types.Dynamics.FixedInitial, p_start = p_network, T_start = T_tank_start) "Interno: los demás grupos no necesitan declararlo" annotation(
      Placement(transformation(extent = {{-200, 100}, {-180, 120}})));
    AirInlet air(m_air = m_air) annotation(
      Placement(transformation(extent = {{-200, 60}, {-180, 80}})));
    Compressor C1(PR = 4, eta_is = 0.86) annotation(
      Placement(transformation(extent = {{-160, 60}, {-140, 80}})));
    Intercooler IC(eps = 0.8) annotation(
      Placement(transformation(extent = {{-120, 60}, {-100, 80}})));
    Compressor C2(PR = 4, eta_is = 0.86) annotation(
      Placement(transformation(extent = {{-80, 60}, {-60, 80}})));
    CombustionChamber CC annotation(
      Placement(transformation(extent = {{-40, 60}, {-20, 80}})));
    Turbine GT(eta_is = 0.89) annotation(
      Placement(transformation(extent = {{0, 60}, {20, 80}})));
    Modelica.Blocks.Sources.Constant fuel(k = m_fuel) "Consigna de combustible (punto de enganche del futuro control por SOC)" annotation(
      Placement(transformation(extent = {{-60, 90}, {-40, 110}})));
    SteamGenerator HRSG(p_steam = p_steam, T_steam = T_steam, dT_pinch = dT_pinch) annotation(
      Placement(transformation(extent = {{40, 0}, {60, 30}})));
    SteamTurbine ST(eta_is = 0.80, T_cond = T_cond) annotation(
      Placement(transformation(extent = {{80, 20}, {100, 40}})));
    CondenserDH cond(redeclare package Medium = Water) annotation(
      Placement(transformation(extent = {{120, -10}, {140, 10}})));
    FeedPump FP(p_out = p_steam, eta = 0.75) annotation(
      Placement(transformation(extent = {{80, -40}, {100, -20}})));
    HeatRecovery ECO(redeclare package Medium = Water) annotation(
      Placement(transformation(extent = {{40, -80}, {60, -60}})));
    Chimney chimney annotation(
      Placement(transformation(extent = {{40, -120}, {60, -100}})));
    GeneratorCC G annotation(
      Placement(transformation(extent = {{120, 60}, {140, 80}})));
    StratifiedTank tank(redeclare package Medium = Water, V = V_tank, H = H_tank, nSeg = nSeg, U = U_tank, T_start = T_tank_start, T_min = T_tank_min, T_max = T_tank_max, T_amb = T_ambient, p_bot_start = p_network) annotation(
      Placement(transformation(extent = {{180, -20}, {200, 20}})));
    IdealPump pumpPlant(redeclare package Medium = Water) "Bomba interna central -> depósito" annotation(
      Placement(transformation(extent = {{160, -110}, {140, -90}})));
    Modelica.Blocks.Sources.Constant mPlant(k = m_charge) annotation(
      Placement(transformation(extent = {{180, -80}, {160, -60}})));
    CoolingTower tower(redeclare package Medium = Water, Q_max = Q_tower_max, T_out_set = T_tower_set) annotation(
      Placement(transformation(extent = {{100, -110}, {80, -90}})));
    Modelica.Fluid.Sources.Boundary_pT ref(redeclare package Medium = Water, p = p_network, T = T_tank_start, nPorts = 1) "Referencia de presión interna (vaso de expansión)" annotation(
      Placement(transformation(extent = {{240, -60}, {220, -40}})));
    TankDistrictPort dis(redeclare package Medium = Water) "Unión depósito <-> red" annotation(
      Placement(transformation(extent = {{220, -10}, {240, 10}})));
    Modelica.Blocks.Logical.Hysteresis available(uLow = T_available - dT_available, uHigh = T_available, pre_y_start = true) annotation(
      Placement(transformation(extent = {{220, -100}, {240, -80}})));
    // ================================================================ MONITORIZACIÓN
    Modelica.Units.SI.HeatFlowRate Q_plant = ECO.Q + cond.Q "Calor producido por la central";
    Modelica.Units.SI.HeatFlowRate Q_fuel = CC.Q_fuel "Potencia del combustible (PCI)";
    Real eta_el = G.P_el/max(CC.Q_fuel, 1) "Rendimiento eléctrico";
    Real eta_useful = (G.P_el + dis.Q + tank.P_useful)/max(CC.Q_fuel, 1) "Aprovechamiento instantáneo (elec. + calor entregado + variación del depósito)";
    Modelica.Units.SI.Temperature T_tank_top = tank.T_top "T de la capa superior";
    Modelica.Units.SI.Temperature T_tank_bottom = tank.T_bot "T de la capa inferior";
    Modelica.Units.SI.HeatFlowRate Q_tank_loss = tank.Q_loss "Pérdidas del depósito";
  equation
    // ---- ciclo de gas
    connect(air.outlet, C1.inlet);
    connect(C1.outlet, IC.inlet);
    connect(IC.outlet, C2.inlet);
    connect(C2.outlet, CC.inlet);
    connect(CC.outlet, GT.inlet);
    connect(fuel.y, CC.m_fuel);
    connect(GT.outlet, HRSG.gasIn);
    connect(HRSG.gasOut, ECO.gasIn);
    connect(ECO.gasOut, chimney.inlet);
    // ---- ciclo de vapor
    connect(HRSG.steamOut, ST.inlet);
    connect(ST.outlet, cond.inlet);
    connect(cond.outlet, FP.inlet);
    connect(FP.outlet, HRSG.feedIn);
    // ---- generador
    connect(GT.W, G.W_turb);
    connect(C1.W, G.W_comp1);
    connect(C2.W, G.W_comp2);
    connect(ST.W, G.W_st);
    connect(FP.W, G.W_pump);
    // ---- lazo interno de carga: fondo depósito -> bomba -> torre -> economizador -> condensador -> arriba depósito
    connect(tank.port_bot, pumpPlant.port_a);
    connect(pumpPlant.port_b, tower.port_a);
    connect(tower.port_b, ECO.port_a);
    connect(ECO.port_b, cond.port_a);
    connect(cond.port_b, tank.port_top);
    connect(mPlant.y, pumpPlant.m_flow_set);
    connect(ref.ports[1], tank.port_bot);
    // ---- descarga hacia la red (caudal del PumpModel)
    connect(tank.port_top, dis.port_a);
    connect(dis.port_b, tank.port_bot);
    connect(dis.port_supply, port_supply);
    connect(port_return, dis.port_return);
    connect(m_flow, dis.m_flow_in);
    // ---- salidas
    available.u = dis.T_supply;
    districtAvailable = available.y;
    T_supply = dis.T_supply;
    T_return = dis.T_return;
    Q_delivered = dis.Q;
    P_el = G.P_el;
    Q_rejected = tower.Q;
    SOC = tank.E_useful/max(tank.E_capacity, 1);
    annotation(
      Icon(coordinateSystem(extent = {{-100, -100}, {100, 100}}), graphics = {Rectangle(extent = {{-100, 100}, {100, -100}}, lineColor = {0, 0, 0}, fillColor = {255, 245, 230}, fillPattern = FillPattern.Solid, radius = 8), Rectangle(extent = {{-80, 70}, {-20, -60}}, lineColor = {0, 0, 0}, fillColor = {0, 118, 207}, fillPattern = FillPattern.VerticalCylinder, radius = 15), Rectangle(extent = {{-80, 70}, {-20, 20}}, lineColor = {0, 0, 0}, fillColor = {220, 60, 40}, fillPattern = FillPattern.VerticalCylinder, radius = 15), Text(extent = {{-10, 80}, {90, 60}}, textString = "HEAT SUPPLY"), Text(extent = {{-10, 58}, {90, 38}}, textString = "+ STORAGE"), Line(points = {{-20, 40}, {90, 40}}, color = {191, 0, 0}, thickness = 1), Line(points = {{-20, -40}, {90, -40}}, color = {0, 0, 255}, thickness = 1), Text(extent = {{0, 30}, {90, 14}}, textString = "SUPPLY OUT", textColor = {191, 0, 0}), Text(extent = {{0, -14}, {90, -30}}, textString = "RETURN IN", textColor = {0, 0, 255}), Text(extent = {{10, 98}, {60, 84}}, textString = "m_flow"), Text(extent = {{-150, 140}, {150, 115}}, textString = "%name", textColor = {0, 0, 255})}),
      Diagram(coordinateSystem(extent = {{-210, -130}, {250, 130}})),
      Documentation(info = "<html>
<h3>Heat Supply + Storage: bloque listo para conectar</h3>
<p>Ciclo combinado (turbina de gas + HRSG + turbina de vapor de contrapresión), depósito estratificado de 200 m³ y torre de refrigeración, todo dentro de este bloque.</p>
<h4>Conexión (convención del grupo Pipes)</h4>
<table border=\"1\" cellspacing=\"0\" cellpadding=\"3\">
<tr><th>Conector</th><th>Conectar a</th><th>Qué hace</th></tr>
<tr><td><code>port_supply</code></td><td><code>pipeSupply.port_in</code></td><td>Fija la T de impulsión (agua de arriba del depósito)</td></tr>
<tr><td><code>port_return</code></td><td><code>pipeReturn.port_out</code></td><td>Lee la T de retorno (Q_flow = 0)</td></tr>
<tr><td><code>m_flow</code></td><td><code>PumpModel.m_flow</code></td><td>Caudal de la red. 0 = no sale agua ni calor</td></tr>
<tr><td><code>districtAvailable</code></td><td><code>HXController.districtAvailable</code></td><td>true si T impulsión &gt; 60 °C (opcional)</td></tr>
</table>
<p>Calor entregado: <code>Q_delivered = m_flow·cp·(T_supply - T_return)</code>.</p>
<p>En cada conexión HeatPort debe haber <b>un solo</b> bloque que fije T. No hace falta declarar <code>system</code> fuera: está dentro del bloque.</p>
<h4>Limitaciones actuales</h4>
<ul><li>Central a carga constante (sin control por SOC): el exceso de calor se tira en la torre.</li>
<li>La torre actúa sobre el retorno interno a 55 °C, no sobre el estado del depósito.</li></ul>
</html>"));
  end HeatSupplyStorage;

  // ======================================================================
  //  EJEMPLO DE CONEXIÓN (solo para ver cómo se engancha)
  // ======================================================================

  package Ejemplos "Ejemplo mínimo de conexión del bloque"
    extends Modelica.Icons.ExamplesPackage;

    model RedFicticia "Sustituto de tuberías + HX + casas: lee T de impulsión, devuelve T de retorno (misma convención que Pipes)"
      parameter Modelica.Units.SI.HeatFlowRate Q_dem = 1e6 "Calor que pide la red";
      parameter Modelica.Units.SI.Temperature T_ret_min = 323.15 "El retorno no baja de 50 °C";
      parameter Modelica.Units.SI.SpecificHeatCapacity cp = 4186;
      Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_in "Impulsión (lee T)" annotation(
        Placement(transformation(extent = {{-110, 30}, {-90, 50}})));
      Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_out "Retorno (fija T)" annotation(
        Placement(transformation(extent = {{-110, -50}, {-90, -30}})));
      Modelica.Blocks.Interfaces.RealInput m_flow(unit = "kg/s") annotation(
        Placement(transformation(origin = {0, 120}, extent = {{-20, -20}, {20, 20}}, rotation = -90)));
      Modelica.Units.SI.HeatFlowRate Q "Calor tomado";
    equation
      port_in.Q_flow = 0;
      Q = min(Q_dem, max(m_flow, 0)*cp*max(port_in.T - T_ret_min, 0));
      port_out.T = port_in.T - Q/(max(m_flow, 1e-4)*cp);
      annotation(
        Icon(graphics = {Rectangle(extent = {{-100, 100}, {100, -100}}, lineColor = {0, 0, 0}, fillColor = {230, 240, 255}, fillPattern = FillPattern.Solid), Text(extent = {{-80, 30}, {80, -30}}, textString = "Red ficticia")}));
    end RedFicticia;

    model Test_Bloque "Bloque + bomba on/off (12 h ON / 12 h OFF) + red ficticia de 1 MW"
      extends Modelica.Icons.Example;
      HeatSupplyStorage plant annotation(
        Placement(transformation(extent = {{-60, -20}, {-20, 20}})));
      Modelica.Blocks.Sources.BooleanPulse pumpOn(period = 86400, width = 50) "Sustituye a ControlSystem" annotation(
        Placement(transformation(extent = {{-100, 50}, {-80, 70}})));
      Modelica.Blocks.Math.BooleanToReal pump(realTrue = 12, realFalse = 0) "Sustituye a PumpModel (12 kg/s)" annotation(
        Placement(transformation(extent = {{-60, 50}, {-40, 70}})));
      RedFicticia network(Q_dem = 1e6) annotation(
        Placement(transformation(extent = {{20, -20}, {60, 20}})));
    equation
      connect(pumpOn.y, pump.u);
      connect(pump.y, plant.m_flow);
      connect(pump.y, network.m_flow);
      connect(plant.port_supply, network.port_in);
      connect(network.port_out, plant.port_return);
      annotation(
        experiment(StartTime = 0, StopTime = 172800, Tolerance = 1e-06, Interval = 60));
    end Test_Bloque;
  end Ejemplos;

  annotation(
    uses(Modelica(version = "4.1.0")));
end CicleGas2;
