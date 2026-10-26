# Auditoría de reproducibilidad

Este documento relaciona los procedimientos computacionales descritos en el informe *Producto 1.3. Estudio de la contaminación del aire con la morbilidad y mortalidad* (versión 2, agosto de 2026; archivo `V3_Producto 1.3_mortalidad_AH_26_8_2026Final_SIN_PM10_SO2.docx`) con los archivos de este repositorio. También registra las verificaciones realizadas y las diferencias encontradas entre el informe y el código.

No incluye resultados numéricos ni interpretaciones. Para eso, consulte el informe.

## 1. Alcance del repositorio

El repositorio contiene el último tramo del análisis de efectos a largo plazo: la modelación con regresión binomial negativa de la mortalidad natural, circulatoria y respiratoria por sector censal, a partir de tres bases analíticas ya construidas. Las etapas anteriores, que produjeron esas bases, y los demás análisis del informe se hicieron con otras herramientas (ArcGIS Pro, Stata, la herramienta de filtro espacial y otros scripts de R) cuyos archivos no se entregaron.

```text
Registros SDS ─┐
Censo 2018 ────┼─► [geocodificación, agregación por sector, Kriging, ESF] ─► data/MOD*.xlsx ─► scripts/<periodo>/bn_*.R
RMCAB ─────────┘            (no incluido en el repositorio)                     (incluido)          (incluido)
```

## 2. Flujo implementado en cada script

Los 18 scripts (`scripts/<periodo>/bn_<contaminante>_<periodo>.R`) tienen la misma estructura. Solo cambian la base de entrada, el contaminante y las excepciones señaladas en la sección 5.

1. Lectura de la base del periodo: `data/MOD1024mayor18F.xlsx`, `data/MOD1015mayor18F.xlsx` o `data/MOD1624mayor18F.xlsx`.
2. Variables derivadas:
   - `male_cat = prop_male >= 0.45` y `age60_cat2 = prop_age60 >= 0.20`.
   - Agrupaciones de estrato `estrato_grupoA` a `estrato_grupoD` (no entran en los modelos).
   - Tasas crudas por 10.000 con denominador `MAYORES_20`.
   - Exposición escalada (`PM2.5/5`, `PM10/10`, `NO2/5`, `OZONO/10`, `SO2/5`, `CO/5`) y sus terciles (`*_q5`), calculados con `quantile(probs = seq(0, 1, 1/3))`.
   - Terciles del IPM (`TERCIPM`) a partir de `IPM_PROMEDIO`.
3. Modelos `MASS::glm.nb(..., maxit = 200)` con `offset(log(MAYORES_20))`:

   | Objeto | Desenlace | Especificación |
   |---|---|---|
   | `M9` | natural | sexo + edad + terciles del contaminante + `TERCIPM` + `sfilt_nat_*` |
   | `M10` | natural | como M9, con interacción `TERCIPM * terciles del contaminante` |
   | `mod11` (bucle) | natural | por estrato de `TERCIPM`: sexo + edad + terciles + `sfilt_nat_*` |
   | `mod12` (bucle) | circulatoria | por estrato de `TERCIPM`: sexo + edad + terciles + `sfilt_cir_*` |
   | `M13` | circulatoria | sexo + edad + terciles + `TERCIPM` + `sfilt_cir_*` |
   | `mod14` (bucle) | respiratoria | por estrato de `TERCIPM`: sexo + edad + terciles + `sfilt_res_*` |
   | `M15` | respiratoria | sexo + edad + terciles + `TERCIPM` + `sfilt_res_*` |

4. Tablas de IDR, `exp(coef)` con IC 95 % por verosimilitud perfilada (`confint`) y valor p. Forest plots de M9, M13 y M15.
5. `VGAM::AIC()`, gráficos de diagnóstico (`plot()` de M9, M13 y M15), cociente devianza/gl y `DescTools::PseudoR2()` (McFadden y Nagelkerke).

## 3. Matriz de correspondencia

Clasificación de la reproducibilidad:

- **Reproducible**: se reproduce con los archivos del repositorio.
- **Condicionada**: el código está, pero requiere un insumo que no se versiona o que se recibió precalculado.
- **No reproducible**: no hay código ni insumos en el repositorio.

| # | Procedimiento | Apartado del informe | Script | Entrada | Producto computacional | Reproducibilidad | Limitaciones o faltantes |
|---|---|---|---|---|---|---|---|
| 1 | Normalización de direcciones y geocodificación (OSM, API ArcGIS, ArcGIS Pro, HERE), validación | 2.1, 3.1; Figuras 1 y 3; Tabla 2 | — | Microdatos de defunciones SDS 2010–2024 | Puntos geocodificados | No reproducible | Faltan los scripts de R de normalización y geocodificación, los procedimientos de ArcGIS y los microdatos (restringidos) |
| 2 | Asignación a sector censal (intersección y vecino más cercano a 100 m) y agregación de conteos por causa | 2.2.1, 3.1 | — | Puntos geocodificados, MGN DANE 2018 | Conteos `total_*` por sector | No reproducible | Proceso en ArcGIS Pro sin documentación ejecutable |
| 3 | Interpolación Kriging de contaminantes y variables meteorológicas; representatividad de estaciones >= 75 % | Notas de las Tablas 3 a 9; Figura 4 | — | Datos horarios de la RMCAB | `PM2.5`, `PM10`, `NO2`, `CO`, `OZONO`, `SO2`, `eBC`, meteorología | No reproducible | Faltan el código de Kriging y los datos de estaciones |
| 4 | Población (CNPV 2018), IPM, estrato, proporciones de hombres y de 60 años y más | 2.2.1, 3.2.3 | — | CNPV 2018 | `MAYORES_20`, `IPM_PROMEDIO`, `prop_male`, `prop_age60`, `va1_estrato` | No reproducible | Falta el código que unió el censo a los sectores |
| 5 | Filtros espaciales por vectores propios (ESF) | 2.2.1 y 2.2.3 ("herramienta filtro espacial versión Beta 1.05") | — (se usan precalculados) | Bases analíticas | `sfilt_{nat,cir,res}_{PM25,PM10,NO2,OZONO,SO2}` | Condicionada | Los valores se usan como vienen en las bases; no se puede regenerarlos. No hay filtro para CO |
| 6 | Construcción de las bases analíticas por periodo | 2.2.1, 3.2.3 | — | Salidas de 1 a 5 | `data/MOD*.xlsx` | Condicionada | Las bases se entregan terminadas y no se versionan (ver `data/README.md`) |
| 7 | Tasas crudas, SMR y tasas bayesianas (Poisson con intercepto aleatorio) | 2.2.1, 3.2.2; Tablas 5 y 6; Figura 8 | — | Conteos y población por sector | Tasas por 100.000 | No reproducible | Falta el script de Stata (`mepoisson`). Según el informe y los comentarios del documento, estas tasas no entran en los modelos |
| 8 | Estadística descriptiva por sector | 3.2.1, 3.2.3; Tablas 3, 4, 7, 8 y 9 | — | Bases por sector | Tablas descriptivas | No reproducible | Ningún script calcula estas tablas. Los scripts calculan `tasa_cruda*` por 10.000, pero no las resumen |
| 9 | Matriz de correlación y mapas temáticos | 3.2.1, 3.2.3; Figuras 5, 6, 7, 10 y 11 | — | Bases por sector y cartografía | Figuras | No reproducible | Faltan el código y la capa geográfica de sectores |
| 10 | Curvas LOESS entre exposición y tasas | 3.2.3; Figura 9 | — | Bases por sector | Figura | No reproducible | Falta el código |
| 11 | Exposición escalada (incrementos de 5 o 10 µg/m³) y terciles | 2.2.1, 3.2.4 | `bn_*.R` | `data/MOD*.xlsx` | `*_c`, `*_q5` | Condicionada (datos) | Ver la sección 5, puntos 7 y 8 |
| 12 | Covariables binarias de sexo y edad y terciles del IPM | 2.2.1 | `bn_*.R` | `data/MOD*.xlsx` | `male_cat`, `age60_cat2`, `TERCIPM` | Condicionada (datos) | — |
| 13 | Modelos binomiales negativos ajustados (natural, circulatoria y respiratoria), 2010–2024 | 3.2.4; Tablas 10 y 11 | `scripts/2010_2024/bn_*_2010_2024.R` (M9, M13 y M15) | `data/MOD1024mayor18F.xlsx` | Tablas IDR en consola | Condicionada (datos) | Verificado para PM2.5, O3 y CO; NO2 no coincide (sección 5, punto 1). El informe omite PM10 y SO2 en este periodo, aunque los scripts existen |
| 14 | Modelos estratificados por terciles del IPM, 2010–2024 | 3.2.4; Tablas 12, 13 y 14 | `scripts/2010_2024/bn_*_2010_2024.R` (mod11, mod12 y mod14) | `data/MOD1024mayor18F.xlsx` | Tablas IDR por estrato | Condicionada (datos) | Los AIC y pseudo-R² de los terciles 1 y 2 del IPM no se calculan en los scripts (sección 5, punto 3) |
| 15 | Análisis de sensibilidad por periodo: 2010–2015 | 2.2.1, 3.2.4; Tablas 15 a 19 | `scripts/2010_2015/bn_*_2010_2015.R` | `data/MOD1015mayor18F.xlsx` | Tablas IDR | Condicionada (datos) | Verificado para los seis contaminantes en M9, M13 y M15; mismas limitaciones que en los puntos 13 y 14 |
| 16 | Análisis de sensibilidad por periodo: 2016–2024 | 2.2.1, 3.2.4; Tablas 20 a 24 | `scripts/2016_2024/bn_*_2016_2024.R` | `data/MOD1624mayor18F.xlsx` | Tablas IDR | Condicionada (datos) | Verificado para los seis contaminantes en M9, M13 y M15; mismas limitaciones que en los puntos 13 y 14 |
| 17 | Selección del modelo por AIC y devianza | 2.2.1 | `bn_*.R` | — | `VGAM::AIC()`, `Dev/gl` | Condicionada (datos) | La comparación incluye solo el último estrato de cada bucle |
| 18 | Diagnóstico gráfico (residuos de Pearson, estandarizados, Q-Q, leverage) | 2.2.1 | `bn_*.R` | — | PDF en `outputs/figures/` | Condicionada (datos) | Solo para M9, M13 y M15 |
| 19 | Colinealidad mediante VIF | 2.2.1, 3.2.4 | — | — | — | No reproducible | Ningún script calcula el VIF. Los scripts originales cargaban `car`, pero no llamaban a `vif()` |
| 20 | Pseudo-R² de McFadden y Nagelkerke | 2.2.1, 3.2.4 | `bn_*.R` | — | Consola | Condicionada (datos) | Igual que el punto 17 para los modelos estratificados |
| 21 | Asociaciones con la exposición continua por contaminante | 3.2.4 (párrafos que siguen a la Tabla 10) | — | — | — | No reproducible | Los scripts solo modelan la exposición en terciles; no hay modelos con exposición continua |
| 22 | Modelo con interacción IPM × contaminante (M10) | No se reporta | `bn_*.R` | — | Consola | Condicionada (datos) | Se ejecuta, pero sus resultados no aparecen en el informe |
| 23 | Carbono negro (eBC) y mortalidad, 2022–2024 | 3.2.4 (texto posterior a la Tabla 24); Figura 11 | — | Base `BD_eBC` (descrita en el diccionario) | — | No reproducible | Faltan la base `BD_eBC` y el código |
| 24 | Índice de Moran global y LISA bivariado | 2.2.3, 3.2.3; Figuras 12, 13 y 14 | — | Bases por sector y geometría | Mapas e índices | No reproducible | Falta el código. Los scripts originales cargaban `spdep` y `sf`, pero no los usaban. Según un comentario del informe, este análisis usó toda la población, no solo los adultos |
| 25 | Métricas de desigualdad (curva de concentración, índice de la pendiente, índice relativo) | 2.2.3, 3.2.4; Tabla 25 | — | — | — | No reproducible | Falta el código |
| 26 | Efectos a corto plazo sobre la morbilidad atendida (GAM cuasi-Poisson con rezago distribuido no lineal) | 2.2.2, 3.3; Tabla 26; Figuras 15 a 18 | — | RIPS SDS 2010–2023 por localidad | — | No reproducible | Faltan los datos RIPS, las series diarias de exposición y el código |
| 27 | Anexos 1 a 6 (análisis exploratorios) | 6 | — | — | — | No reproducible | No se entregaron. El Anexo 7 ("Script") corresponde a los scripts de este repositorio |

## 4. Verificación realizada

La verificación se hizo en Windows 11 con R 4.5.0 y las versiones de paquetes registradas en `renv.lock`. El informe menciona R 4.5.2 (apartado 2.2.3) y RStudio 4.4.1 (apartado 2.2.2); no hay registro del entorno original de paquetes.

1. **Scripts originales.** El script original de PM2.5 2010–2024, con solo la ruta de trabajo cambiada, se detiene en `rename(STP27_PERS = STP27_PERS.x)`. Las bases entregadas ya contienen `STP27_PERS` y `MAYORES_20`, y no `STP27_PERS.x` ni `MAYORES_20AÑOS`. Con un renombrado condicional (`any_of`), los 18 scripts originales se ejecutan sin errores y todos los modelos convergen.
2. **Scripts reorganizados.** `Rscript --vanilla scripts/00_ejecutar_todo.R`, ejecutado desde la raíz, termina sin errores en los 18 scripts y produce 18 registros y 72 PDF.
3. **Equivalencia.** La salida de consola de los scripts reorganizados se comparó línea a línea con la de los originales del punto 1. Las únicas diferencias son las impresiones eliminadas (`getwd()`, `names(bdf)`, `class()`) y los mensajes de carga de los paquetes que ya no se cargan. Resúmenes de modelos, tablas IDR, AIC, pseudo-R², terciles y conteos son idénticos.
4. **Contraste con el informe.** Se compararon los IDR e IC 95 % de los terciles de exposición de M9, M13 y M15 con las Tablas 10, 15 y 20:
   - Coinciden, hasta el redondeo a dos decimales, en 15 de las 16 combinaciones de periodo y contaminante que reporta el informe. La Tabla 10 no incluye PM10 ni SO2 para 2010–2024, así que esas dos combinaciones solo se ejecutaron.
   - No coinciden en NO2 2010–2024 (sección 5, punto 1).
   - Por muestreo, también coinciden los modelos estratificados de PM2.5 y NO2 2010–2024 (Tablas 12 a 14) y los AIC y pseudo-R² del tercil 3 del IPM.
5. **Entorno.**
   - `renv.lock` se generó con `renv::snapshot()` a partir de la biblioteca en la que se ejecutó la verificación. Contiene los 6 paquetes que usan los scripts, `renv` y sus dependencias.
   - `renv::restore()` en una copia limpia del proyecto descargó los 69 paquetes, pero no pudo instalar 19 que requieren compilación, porque el equipo de verificación no tiene Rtools. Por eso la restauración exacta en Windows queda condicionada a disponer de Rtools 4.5 y no se verificó completamente.
   - Como alternativa, se instalaron las versiones vigentes en CRAN de los 6 paquetes en una biblioteca vacía y se ejecutó el flujo completo. La salida de consola de los 18 scripts fue idéntica a la obtenida con las versiones de `renv.lock`.

## 5. Diferencias entre el informe y el código

1. **NO2, 2010–2024 (Tablas 10 y 11).** Los IDR y los AIC que reporta el informe para M9, M13 y M15 no coinciden con los que produce `scripts/2010_2024/bn_NO2_2010_2024.R` con `data/MOD1024mayor18F.xlsx`; los pseudo-R² sí coinciden. Los modelos estratificados de NO2 del mismo periodo (Tablas 12 a 14) sí coinciden. No fue posible identificar con qué versión del script o de la base se obtuvieron esos valores.
2. **Filtro espacial de M14 en NO2 2010–2024.** El modelo respiratorio estratificado usa `sfilt_res_PM25` en lugar de `sfilt_res_NO2`. En los otros periodos y contaminantes se usa el filtro del contaminante correspondiente. Los valores de NO2 de la Tabla 14 corresponden a la especificación con `sfilt_res_PM25`. El código no se modificó.
3. **AIC y pseudo-R² por estrato.** `mod11`, `mod12` y `mod14` se sobrescriben en cada vuelta del bucle, así que `VGAM::AIC()` y `PseudoR2()` solo evalúan el tercil 3 del IPM. Los valores de los terciles 1 y 2 que aparecen en las Tablas 12 a 14, 17 a 19 y 22 a 24 no se generan con los scripts entregados. Probablemente se calcularon de forma interactiva.
4. **Etiquetas de terciles de NO2 en el informe.** En las Tablas 15, 16, 20 y 21, los intervalos de NO2 corresponden a los terciles de PM10 2010–2024, no a los de NO2 del periodo. Los valores de IDR sí corresponden a NO2. La misma confusión aparece en las etiquetas manuales de los forest plots de M13 y M15 en `bn_NO2_2010_2024.R`.
5. **Orden de etiquetas en los forest plots.** En los modelos con filtro espacial, el vector de etiquetas pone "Filtro espacial" en la quinta posición, pero el coeficiente del filtro es el último. Por eso las tres últimas etiquetas de cada forest plot no corresponden a sus estimaciones. Las tablas IDR impresas no tienen este problema, y el informe no incluye estos gráficos.
6. **Población de referencia.** El informe describe el análisis en personas de 18 años y más. El denominador del código es `MAYORES_20` (población de 20 años y más del CNPV 2018). Un comentario de la autora en el documento confirma que se usó el dato del DANE para 20 años y más.
7. **Escalado de la exposición.** El informe habla de exposición "centrada" en 5 o 10 µg/m³; el código divide la concentración por 5 o 10. Además, el diccionario de variables da otros valores de referencia para las variables `_c` (por ejemplo, 15 µg/m³ para PM10 y 10 µg/m³ para NO2), que no coinciden con el código. Como los modelos usan terciles, el escalado solo afecta las etiquetas de los intervalos.
8. **Variable de resultado.** El informe indica que la variable de resultado es la tasa de mortalidad cruda. En el código, el desenlace es el conteo de defunciones con `offset(log(MAYORES_20))`. Las tasas crudas se calculan, pero no entran en los modelos.
9. **CO sin filtro espacial.** Las bases no contienen filtros para CO, así que los modelos de CO no lo incluyen. El informe lo reconoce en el texto, pero las notas de las tablas indican un ajuste por filtro espacial para todos los contaminantes.
10. **Comentario sobre M10.** El código original anota que M10 "no converge". En la verificación, M10 convergió en los 18 scripts.

## 6. Insumos y pasos externos al repositorio

- Las bases `data/MOD*.xlsx` (no versionadas) deben solicitarse al equipo del proyecto.
- Los filtros espaciales se usan precalculados; no hay forma de regenerarlos desde el repositorio.
- Ningún paso manual interviene entre la lectura de las bases y la generación de las tablas: cada script es autocontenido y no depende de objetos de otra sesión.

## 7. Correspondencia con los nombres originales de los scripts

Los scripts originales están en el primer commit de la rama `reproducibilidad` (`git show ca2e94f --stat`). Los nombres originales se conservan en la cabecera de cada script.

| Script actual | Nombre original (`Script_26_8_2026.zip`) |
|---|---|
| `scripts/2010_2024/bn_PM25_2010_2024.R` | `2010_2024/TercilesIPM_Model_ RBNIN_18_8_2026_PM25_sin202021deaths_Circ_resFp_2010_2024may18ENV_26_8_2026.R` |
| `scripts/2010_2024/bn_PM10_2010_2024.R` | `2010_2024/TercilesIPM_Model_ RBNIN_21_8_2026_PM10_sin202021deaths_Circ_resFp_2010_2024may18ENV_26_8_2026.R` |
| `scripts/2010_2024/bn_NO2_2010_2024.R` | `2010_2024/TercilesIPM_Model_ RBNIN_19_8_2026_NO2_sin202021deaths_Circ_resFp_2010_2024may18_ENV_26_8_2026.R` |
| `scripts/2010_2024/bn_OZONO_2010_2024.R` | `2010_2024/TercilesIPM_Model_ RBNIN_21_8_2026_OZONO_sin202021deaths_Circ_resFp_2010_2024may18_ENV_26_8_2026.R` |
| `scripts/2010_2024/bn_SO2_2010_2024.R` | `2010_2024/TercilesIPM_Model_ RBNIN_21_8_2026_SO2_sin202021deaths_Circ_resFp_2010_2024may18_ENV_26_8_2026.R` |
| `scripts/2010_2024/bn_CO_2010_2024.R` | `2010_2024/TercilesIPM_Model_ RBNIN_21_8_2026_CO_sin202021deaths_Circ_resFp_2010_2024may18_ENV_26_8_2026.R` |
| `scripts/2010_2015/bn_PM25_2010_2015.R` | `2010_2015/TercilesIPM_Model_ RBNIN_21_8_2026_PM25_sin202021deaths_Circ_resFp_2010_2015may18_ENV_26_8_2026.R` |
| `scripts/2010_2015/bn_PM10_2010_2015.R` | `2010_2015/TercilesIPM_Model_ RBNIN_21_8_2026_PM10_sin202021deaths_Circ_resFp_2010_2015may18_ENV_26_8_2026.R` |
| `scripts/2010_2015/bn_NO2_2010_2015.R` | `2010_2015/TercilesIPM_Model_ RBNIN_21_8_2026_NO2_sin202021deaths_Circ_resFp_2010_2015may18_ENV_26_8_2026_ENV_26_8_2026.R` |
| `scripts/2010_2015/bn_OZONO_2010_2015.R` | `2010_2015/TercilesIPM_Model_ RBNIN_21_8_2026_OZONO_sin202021deaths_Circ_resFp_2010_2015may18_ENV_26_8_2026.R` |
| `scripts/2010_2015/bn_SO2_2010_2015.R` | `2010_2015/TercilesIPM_Model_ RBNIN_21_8_2026_SO2_sin202021deaths_Circ_resFp_2010_2015may18_ENV_26_8_2026.R` |
| `scripts/2010_2015/bn_CO_2010_2015.R` | `2010_2015/TercilesIPM_Model_ RBNIN_21_8_2026_CO_sin202021deaths_Circ_resFp_2010_2015may18_ENV_26_8_2026.R` |
| `scripts/2016_2024/bn_PM25_2016_2024.R` | `2016_2024/TercilesIPM_Model_ RBNIN_21_8_2026_PM25_sin202021deaths_Circ_resFp_2016_2024may18_ENV_26_8_2026.R` |
| `scripts/2016_2024/bn_PM10_2016_2024.R` | `2016_2024/TercilesIPM_Model_ RBNIN_21_8_2026_PM10_sin202021deaths_Circ_resFp_2016_2024may18_ENV_26_8_2026.R` |
| `scripts/2016_2024/bn_NO2_2016_2024.R` | `2016_2024/TercilesIPM_Model_ RBNIN_21_8_2026_NO2_sin202021deaths_Circ_resFp_2016_2024may18_ENV_26_8_2026.R` |
| `scripts/2016_2024/bn_OZONO_2016_2024.R` | `2016_2024/TercilesIPM_Model_ RBNIN_21_8_2026_OZONO_sin202021deaths_Circ_resFp_2016_2024may18_ENV_26_8_2026.R` |
| `scripts/2016_2024/bn_SO2_2016_2024.R` | `2016_2024/TercilesIPM_Model_ RBNIN_21_8_2026_SO2_sin202021deaths_Circ_resFp_2016_2024may18_ENV_26_8_2026.R` |
| `scripts/2016_2024/bn_CO_2016_2024.R` | `2016_2024/TercilesIPM_Model_ RBNIN_21_8_2026_CO_sin202021deaths_Circ_resFp_2016_2024may18ENV_26_8_2026.R` |

## 8. Cambios respecto de los scripts originales

Todos los cambios pueden revisarse con `git diff ca2e94f -- scripts/`.

- Se eliminaron `getwd()` y `setwd()` con ruta absoluta. La lectura ahora usa `file.path("data", ...)`, relativa a la raíz del repositorio.
- El renombrado de `STP27_PERS.x` y `MAYORES_20AÑOS` ahora es condicional (`rename(any_of(...))`). Sin este cambio, los scripts no se ejecutan con las bases entregadas.
- De los 27 paquetes que se cargaban, se conservan los 6 que el código usa: `MASS`, `readxl`, `dplyr`, `VGAM`, `ggplot2` y `DescTools`. La equivalencia de resultados se verificó (sección 4, punto 3).
- Se eliminaron impresiones de depuración (`names(bdf)`, `class(bdf$TERCIPM)`) y una llamada duplicada a `library(dplyr)`.
- Se eliminaron los comentarios con intervalos de terciles escritos a mano, porque en varios scripts no correspondían al periodo; el código imprime los valores reales con `levels()`.
- Se corrigieron títulos de sección que no describían el código ("PM2.5 continuo" en M10, "quintiles" en lugar de terciles, desenlace equivocado en M13 y M15) y se añadió una cabecera uniforme con propósito, entrada, salida y observaciones.
- Se uniformaron separadores, espacios finales y líneas en blanco.

No se modificaron fórmulas, filtros, definiciones de variables, puntos de corte, parámetros de `glm.nb` ni el orden de las operaciones.
