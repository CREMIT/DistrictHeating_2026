# Análisis de sensibilidad del distrito completo

Se cambia un parámetro cada vez en `CompleteDistrict` y se compara con el caso base.
8 días desde el 1 de enero; el primero se descarta (arranque) y los resultados son medias de los 7 siguientes.

## Contenido
- `models/`: copias de los modelos. Cambios respecto a los originales: `Pipes.mo` (interacción térmica ida-retorno) y `CompleteDistrict.mo` (parámetros de tubería en el nivel superior).
- `results/runs.csv`: todos los casos. `results/sensitivity.csv`: cambio con el valor bajo y alto de cada parámetro.
- `results/1_tornado.png`, `2_perdidas.png`, `3_temperaturas.png`.

## Repetir el estudio (Windows, OpenModelica 1.27.1, Python con numpy, pandas y matplotlib)
```
python patch_models.py     # copia los modelos y aplica los cambios
python build_model.py      # compila (1 min)
python run_sweep.py        # 52 simulaciones, unos 17 min (8 a la vez, 300 MB cada una)
python analyse.py          # tablas y gráficas
```
La ruta de OpenModelica (`OM_BIN`) y los casos (`SWEEP`) están en `run_sweep.py`.
Si cambias un modelo, borra `results/series/` antes de repetir: los casos ya hechos se saltan.
Las series temporales de cada caso se guardan ahí y no se suben a GitHub (27 MB).

## Interacción entre tuberías
En el modelo original `Distance_pipes` no aparecía en ninguna ecuación. Para dos tuberías iguales y paralelas:

    R_mutua = ln(1 + (2·profundidad/distancia)²) / (4·π·λ_suelo)

Con las tuberías muy separadas se recupera el modelo original (caso `check_no_interaction`).

## Limitaciones
- No se calcula la caída de presión ni el consumo de la bomba: caudal y diámetro no muestran su coste eléctrico.
- El suelo se trata en régimen permanente. El retardo de 1 h de la interacción es numérico, no físico.
- Bomba a caudal constante y planta a carga constante: el calor sobrante va a la torre.
- Solo una semana de invierno. Los porcentajes no son anuales.
- `T_tower_338.15` y `m_charge_9.0` superan 100 °C de impulsión en algún momento, por encima de la condensación (100 °C): no son físicamente válidos en esos picos.
- Efectos muy pequeños (menos de unos 3 kW en calor entregado) pueden deberse al momento en que conmutan los termostatos.
