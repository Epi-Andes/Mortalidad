# Datos de entrada

Los scripts de modelación leen tres bases analíticas en formato Excel, una por periodo. Cada fila corresponde a un sector censal urbano de Bogotá (marco geoestadístico DANE 2018). Las bases ya contienen los conteos de defunciones agregados, las concentraciones estimadas de contaminantes, las covariables sociodemográficas y los filtros espaciales. No contienen registros individuales.

| Archivo | Periodo de las defunciones | Filas | Columnas | Script que la usa |
|---|---|---|---|---|
| `MOD1024mayor18F.xlsx` | 2010–2024, sin 2020 ni 2021 | 623 | 88 | `scripts/2010_2024/bn_*_2010_2024.R` |
| `MOD1015mayor18F.xlsx` | 2010–2015 | 622 | 93 | `scripts/2010_2015/bn_*_2010_2015.R` |
| `MOD1624mayor18F.xlsx` | 2016–2024, sin 2020 ni 2021 | 623 | 93 | `scripts/2016_2024/bn_*_2016_2024.R` |
| `Diccionario_variables_13_6_2026.xlsx` | — | — | — | Documentación (no la lee ningún script) |

Cada base tiene una sola hoja (`Sheet 1`). Las columnas adicionales de `MOD1015` y `MOD1624` son duplicados de uniones previas (`SETU_CCDGO.x`, `SETU_CCNCT.y`, `DPTO_CCDGO.x`, entre otras) que los scripts no usan. En `MOD1015mayor18F.xlsx` la columna `eBC` está vacía.

## Variables que usan los scripts

| Variable | Uso en los scripts |
|---|---|
| `total_natural`, `total_circulatoria`, `total_respiratoria` | Desenlaces (conteos de defunciones) |
| `MAYORES_20` | Denominador: `offset(log(MAYORES_20))` y tasas crudas por 10.000 |
| `PM2.5`, `PM10`, `NO2`, `OZONO`, `SO2`, `CO` | Exposición; se divide por 5 o 10 y se agrupa en terciles |
| `IPM_PROMEDIO` | Terciles del índice de pobreza multidimensional (`TERCIPM`) |
| `prop_male`, `prop_age60` | Covariables binarias `male_cat` (>= 0,45) y `age60_cat2` (>= 0,20) |
| `va1_estrato` | Agrupaciones de estrato `estrato_grupoA` a `estrato_grupoD` (no entran en los modelos) |
| `sfilt_{nat,cir,res}_{PM25,PM10,NO2,OZONO,SO2}` | Filtros espaciales (ESF) precalculados por desenlace y contaminante |

No existen columnas `sfilt_*_CO`; por eso los modelos de CO no incluyen filtro espacial.

Las bases ya traen columnas derivadas de una ejecución anterior (`PM25_c`, `PM25_q5`, `male_cat`, `age60_cat2`, `tasa_cruda`, `estrato_grupoA`, etc.). Los scripts las recalculan a partir de las variables originales, así que los valores precalculados no influyen en los modelos.

## Origen y restricciones

Las bases se construyeron a partir de los registros de defunciones de la Secretaría Distrital de Salud de Bogotá (SDS, RUAF-ND), geocodificados y agregados por sector censal. También se usaron la población y el IPM del Censo Nacional de Población y Vivienda 2018 (DANE) y las concentraciones interpoladas por Kriging a partir de la Red de Monitoreo de Calidad del Aire de Bogotá. El procesamiento que produjo estas bases no forma parte de este repositorio (ver `docs/reproducibility.md`).

El uso de la información de la SDS está sujeto a los avales de los comités de ética de la Facultad de Medicina de la Universidad de los Andes (Acta No. 2025260831) y de la SDS (Proyecto SDSCTI20250010). Mientras no se confirme que las bases agregadas pueden redistribuirse, los archivos `MOD*.xlsx` están excluidos del control de versiones (`.gitignore`). Quien necesite reproducir el análisis debe solicitarlas al equipo del proyecto (EpiAndes, Universidad de los Andes) y copiarlas en esta carpeta con los nombres indicados arriba.

## Verificación

`scripts/00_ejecutar_todo.R` comprueba que existan los tres archivos antes de ejecutar los modelos. Para comprobar que una copia recibida es idéntica a la que se usó en la verificación de este repositorio, compare sus sumas SHA-256:

| Archivo | SHA-256 |
|---|---|
| `MOD1024mayor18F.xlsx` | `0684bfdd25c1d7a4573b35a8c4bf2382a71583db7b65d820576722a1809f243b` |
| `MOD1015mayor18F.xlsx` | `a0a50d3dc9ce3df67a46fc21d10fbaaa06e45a0435cbbd011b4f93939437d0d4` |
| `MOD1624mayor18F.xlsx` | `e0514f42df64c8e870bf033d971a8e648beefc9ee90c5d784cc3ed31c4763c66` |
| `Diccionario_variables_13_6_2026.xlsx` | `ef0fad7954a07ce3acd8314415e3d80500e15ac8c2a7979f89c449078362b8d3` |
