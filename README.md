# Mortalidad y contaminación del aire en Bogotá: anexo de reproducibilidad

## Descripción

Este repositorio acompaña el informe *Producto 1.3. Estudio de la contaminación del aire con la morbilidad y mortalidad* (EpiAndes, Universidad de los Andes; proyecto Breathe Cities y Secretaría Distrital de Salud de Bogotá). Contiene los scripts de R, la descripción de los datos de entrada, las dependencias y la documentación necesarios para reproducir la modelación de los efectos a largo plazo de la contaminación del aire sobre la mortalidad natural, circulatoria y respiratoria por sector censal.



## Estructura del repositorio

```text
.
├── README.md
├── Mortalidad.Rproj                Proyecto de RStudio (fija el directorio de trabajo en la raíz)
├── renv.lock                       Versiones de R y de los paquetes usados en la verificación
├── data/
│   ├── README.md                   Descripción de las bases, variables usadas, origen y restricciones
│   ├── Diccionario_variables_13_6_2026.xlsx
│   ├── MOD1024mayor18F.xlsx        Base 2010-2024 
│   ├── MOD1015mayor18F.xlsx        Base 2010-2015 
│   └── MOD1624mayor18F.xlsx        Base 2016-2024 
├── R/
│   └── ejecutar_script.R           Ejecuta un script y guarda sus gráficos en outputs/figures/
├── scripts/
│   ├── 00_ejecutar_todo.R          Ejecuta los 18 scripts en orden
│   ├── 2010_2024/                  bn_<contaminante>_2010_2024.R (6 scripts)
│   ├── 2010_2015/                  bn_<contaminante>_2010_2015.R (6 scripts)
│   └── 2016_2024/                  bn_<contaminante>_2016_2024.R (6 scripts)
├── outputs/                        Se crea al ejecutar
│   ├── logs/                       Salida de consola de cada script y resumen_ejecucion.csv
│   └── figures/                    Forest plots, histogramas y gráficos de diagnóstico (PDF)
└── docs/
    └── reproducibility.md          Correspondencia entre el informe y el código, verificación y limitaciones
```

Cada script de `scripts/<periodo>/` estima, para un contaminante (`PM25`, `PM10`, `NO2`, `OZONO`, `SO2` o `CO`) y un periodo, los modelos de regresión binomial negativa descritos en el apartado 2.2.1 del informe:

- modelos ajustados por terciles del índice de pobreza multidimensional (IPM) para cada causa de muerte;
- modelos estratificados por terciles del IPM;
- un modelo con interacción;
- AIC, pseudo-R² y gráficos de diagnóstico.

La cabecera de cada script indica su propósito, entrada, salidas y observaciones.

## Requisitos

| Requisito | Estado |
|---|---|
| R 4.5.0 (Windows 11, x86_64) | Comprobado: entorno de la verificación. El informe menciona R 4.5.2; no hay registro del entorno original de paquetes |
| Paquetes `MASS`, `readxl`, `dplyr`, `VGAM`, `ggplot2`, `DescTools` y sus dependencias | Versiones fijadas en `renv.lock` (69 paquetes) |
| `renv` (>= 1.0) | Necesario para restaurar el entorno desde `renv.lock` (opción A) |
| Rtools 4.5 (solo Windows) | Necesario para la opción A, porque varias versiones fijadas se compilan desde el código fuente. La opción B no lo requiere |
| Conexión a internet | Necesaria para instalar los paquetes la primera vez |
| Bases `data/MOD*.xlsx` | No incluidas en el control de versiones (ver `data/README.md`) |
| RStudio | Opcional |

No se necesitan bibliotecas del sistema, servicios externos ni otros lenguajes. Con otras versiones 4.x de R los scripts deberían funcionar, pero no se comprobó.

## Preparación del entorno

`renv.lock` registra las versiones de R y de los paquetes con las que se verificó el flujo. Es una instantánea de la biblioteca del equipo de verificación, no del entorno original de la autora, del que no hay registro.

Hay dos formas de preparar el entorno.

### Opción A: versiones exactas con `renv`

CRAN solo publica binarios de Windows y macOS para las versiones vigentes de cada paquete. Cuando una versión fijada en `renv.lock` ya no es la vigente, `renv` la compila desde el código fuente, y en Windows eso requiere [Rtools](https://cran.r-project.org/bin/windows/Rtools/) de la misma versión menor de R (Rtools 4.5 para R 4.5). En la verificación, sin Rtools, 19 de los 69 paquetes no se pudieron compilar.

Desde la raíz del repositorio:

1. Instale `renv` si no lo tiene y active el proyecto. Esto crea `.Rprofile` y `renv/activate.R`:

   ```r
   install.packages("renv")
   renv::activate()
   ```

2. Reinicie R (en RStudio: *Session > Restart R*) para que la sesión use la biblioteca del proyecto, y restaure los paquetes:

   ```r
   renv::restore()
   ```

3. Compruebe que la biblioteca coincide con el lockfile:

   ```r
   renv::status()
   ```

### Opción B: versiones vigentes de CRAN

Sin activar `renv`, instale los seis paquetes que usan los scripts:

```r
install.packages(c("MASS", "readxl", "dplyr", "VGAM", "ggplot2", "DescTools"))
```

Esta opción se verificó el 22/10/2026 con R 4.5.0, instalando en una biblioteca vacía MASS 7.3-66, readxl 1.6.0, dplyr 1.2.1, VGAM 1.1-14, ggplot2 4.0.3 y DescTools 0.99.60. La salida de los 18 scripts fue idéntica a la obtenida con las versiones de `renv.lock`. Versiones posteriores podrían comportarse distinto.

## Datos de entrada

Los scripts leen una base analítica por periodo desde `data/`:

| Periodo | Archivo |
|---|---|
| 2010–2024, sin 2020 ni 2021 | `data/MOD1024mayor18F.xlsx` |
| 2010–2015 | `data/MOD1015mayor18F.xlsx` |
| 2016–2024, sin 2020 ni 2021 | `data/MOD1624mayor18F.xlsx` |

Cada fila es un sector censal de Bogotá con conteos de defunciones agregados, concentraciones estimadas de contaminantes, covariables del Censo 2018 y filtros espaciales precalculados. Estas bases provienen de información de la Secretaría Distrital de Salud sujeta a avales de ética. Por eso no se versionan y deben solicitarse al equipo del proyecto. Copie los archivos en `data/` con los nombres indicados.

En `data/README.md` están las variables que usan los scripts y las sumas SHA-256 para comprobar que los archivos son los mismos de la verificación.

## Ejecución del análisis

Todos los comandos se ejecutan con la raíz del repositorio como directorio de trabajo. En RStudio, abra `Mortalidad.Rproj`.

1. Prepare el entorno (sección anterior).
2. Copie las tres bases en `data/` y, si quiere, verifique sus sumas SHA-256.
3. Ejecute el flujo completo. Desde una terminal:

   ```sh
   Rscript scripts/00_ejecutar_todo.R
   ```

   o desde R o RStudio:

   ```r
   source("scripts/00_ejecutar_todo.R")
   ```

   El script comprueba que existan las bases y ejecuta cada uno de los 18 scripts en una sesión de R independiente, en este orden:

   1. `scripts/2010_2024/` (periodo principal);
   2. `scripts/2010_2015/`;
   3. `scripts/2016_2024/` (análisis de sensibilidad por periodo).

   Dentro de cada periodo, los contaminantes se ejecutan en el orden PM2.5, PM10, NO2, ozono, SO2 y CO. Los scripts no dependen entre sí ni de objetos creados en otra sesión, así que el orden no altera los resultados. En la verificación, el flujo completo tardó unos 3 minutos.

4. Para ejecutar un solo script y guardar sus gráficos:

   ```sh
   Rscript R/ejecutar_script.R scripts/2010_2024/bn_PM25_2010_2024.R
   ```

   También puede abrirlo en RStudio y ejecutarlo completo (*Source*). En ese caso los resultados aparecen en la consola y los gráficos en el panel *Plots*.

### Archivos generados

| Ruta | Contenido |
|---|---|
| `outputs/logs/bn_<contaminante>_<periodo>.log` | Salida de consola: niveles de los terciles, resúmenes de los modelos, tablas de IDR con IC 95 %, AIC y pseudo-R² |
| `outputs/logs/resumen_ejecucion.csv` | Estado de salida (0 = correcto) y duración de cada script |
| `outputs/figures/bn_<contaminante>_<periodo>_NN.pdf` | Cuatro PDF por script: histogramas y forest plots, y diagnóstico de M9, M13 y M15 |

### Verificaciones básicas

- `00_ejecutar_todo.R` termina con el mensaje `Ejecución completa` y `resumen_ejecucion.csv` muestra `estado = 0` en las 18 filas.
- Cada registro contiene `Convergió: TRUE` para todos los modelos y 13 tablas de IDR (12 en `bn_PM25_2010_2024`, que no imprime la tabla de M10).
- `outputs/figures/` contiene 72 PDF.
- Los estratos del IPM tienen 207 o 208 sectores. Las bases tienen 623 sectores (622 en 2010–2015).

## Reproducibilidad y limitaciones

`docs/reproducibility.md` relaciona cada procedimiento del informe con el código, los insumos y su nivel de reproducibilidad. También describe las verificaciones realizadas y las diferencias encontradas entre el informe y el código. En síntesis:

- **Reproducible con los datos de entrada.** La modelación binomial negativa de los apartados 2.2.1 y 3.2.4 del informe, para los tres periodos: modelos ajustados y estratificados por terciles del IPM, AIC, pseudo-R² y diagnóstico gráfico. Requiere las bases `data/MOD*.xlsx`, que no se versionan.
- **Usado como insumo, sin posibilidad de regenerarlo.** Las bases analíticas por sector censal, incluidos los conteos geocodificados, las concentraciones interpoladas por Kriging, las variables del Censo 2018 y los filtros espaciales (ESF).
- **Fuera del alcance de los archivos disponibles.** Geocodificación de defunciones, tasas bayesianas (Stata), estadística descriptiva, mapas, curvas LOESS, VIF, modelos con exposición continua, análisis de carbono negro, autocorrelación espacial (Moran y LISA), métricas de desigualdad y análisis de efectos a corto plazo sobre la morbilidad. Estos procedimientos no tienen código en el repositorio.

Algunas especificaciones del código difieren de lo que describe el informe. Se conservaron sin cambios y se documentan en la sección 5 de `docs/reproducibility.md`.

Los scripts originales, tal como se entregaron en `Script_26_8_2026.zip`, están en el historial de Git. La tabla de equivalencia de nombres está en `docs/reproducibility.md`.
