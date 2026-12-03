# Análisis de efectos a largo plazo de la contaminación del aire sobre la mortalidad

## Descripción

Este repositorio contiene los scripts de R de la modelación de los efectos a largo plazo de la contaminación del aire sobre la mortalidad natural, circulatoria y respiratoria por sector censal en Bogotá. Acompaña el informe *Producto 1.3. Estudio de la contaminación del aire con la morbilidad y mortalidad* (EpiAndes, Universidad de los Andes; proyecto Breathe Cities y Secretaría Distrital de Salud de Bogotá).

Los resultados y su interpretación están en el informe.

## Estructura

```text
.
├── README.md
├── renv.lock                   Paquetes de R necesarios
└── scripts/
    ├── 00_ejecutar_todo.R      Ejecuta los 18 scripts y guarda resultados y gráficos
    ├── 2010_2024/              bn_<contaminante>_2010_2024.R  (periodo principal)
    ├── 2010_2015/              bn_<contaminante>_2010_2015.R  (sensibilidad)
    └── 2016_2024/              bn_<contaminante>_2016_2024.R  (sensibilidad)
```

Hay un script por periodo y contaminante (`PM25`, `PM10`, `NO2`, `OZONO`, `SO2` y `CO`), 18 en total. Cada script estima modelos de regresión binomial negativa para las tres causas de muerte:

- modelos ajustados por terciles del índice de pobreza multidimensional (IPM);
- modelos estratificados por terciles del IPM;
- un modelo con interacción entre IPM y contaminante;
- AIC, pseudo-R² y gráficos de diagnóstico.

La cabecera de cada script describe su propósito, su entrada y sus salidas.

## Datos necesarios

Las bases de datos no se incluyen en el repositorio porque provienen de información de la Secretaría Distrital de Salud sujeta a avales de ética; deben solicitarse al equipo del proyecto (EpiAndes, Universidad de los Andes). Son tres archivos de Excel, uno por periodo, con una fila por sector censal de Bogotá:

| Archivo | Periodo de las defunciones | Scripts que lo usan |
|---|---|---|
| `MOD1024mayor18F.xlsx` | 2010–2024, sin 2020 ni 2021 | `scripts/2010_2024/` |
| `MOD1015mayor18F.xlsx` | 2010–2015 | `scripts/2010_2015/` |
| `MOD1624mayor18F.xlsx` | 2016–2024, sin 2020 ni 2021 | `scripts/2016_2024/` |

Todos los scripts usan estas columnas:

| Columna | Descripción |
|---|---|
| `total_natural` | Defunciones por causas naturales en el sector censal |
| `total_circulatoria` | Defunciones por enfermedades circulatorias (CIE-10 I00-I99) |
| `total_respiratoria` | Defunciones por enfermedades respiratorias |
| `MAYORES_20` | Población adulta del sector censal (CNPV 2018); denominador de las tasas y offset de los modelos |
| `PM2.5`, `PM10`, `NO2`, `OZONO`, `SO2`, `CO` | Concentración promedio estimada de cada contaminante (µg/m³) |
| `IPM_PROMEDIO` | Índice de pobreza multidimensional promedio del sector |
| `prop_male` | Proporción de hombres |
| `prop_age60` | Proporción de personas de 60 años y más |
| `va1_estrato` | Estrato socioeconómico predominante |

Además, cada script usa los filtros espaciales (ESF) de su contaminante:

| Scripts | Columnas de filtro espacial |
|---|---|
| `bn_PM25_*` | `sfilt_nat_PM25`, `sfilt_cir_PM25`, `sfilt_res_PM25` |
| `bn_PM10_*` | `sfilt_nat_PM10`, `sfilt_cir_PM10`, `sfilt_res_PM10` |
| `bn_NO2_*` | `sfilt_nat_NO2`, `sfilt_cir_NO2`, `sfilt_res_NO2` (y `sfilt_res_PM25` en `bn_NO2_2010_2024.R`) |
| `bn_OZONO_*` | `sfilt_nat_OZONO`, `sfilt_cir_OZONO`, `sfilt_res_OZONO` |
| `bn_SO2_*` | `sfilt_nat_SO2`, `sfilt_cir_SO2`, `sfilt_res_SO2` |
| `bn_CO_*` | Ninguna: los modelos de CO no incluyen filtro espacial |

## Pasos para replicar el análisis

### 1. Descargar el repositorio

Clone o descargue este repositorio y ubíquese en su carpeta raíz (la que contiene este README).

### 2. Instalar R y los paquetes

Instale R (https://cran.r-project.org) y, opcionalmente, RStudio. Luego elija una de estas dos opciones.

**Opción A: paquetes con `renv` (mismas versiones registradas en `renv.lock`).** En R, desde la carpeta raíz:

```r
install.packages("renv")
renv::activate()
```

Reinicie R (en RStudio: *Session > Restart R*) y ejecute:

```r
renv::restore()
```

En Windows, `renv` puede necesitar compilar algunos paquetes; para eso hay que instalar [Rtools](https://cran.r-project.org/bin/windows/Rtools/) correspondiente a su versión de R.

**Opción B: instalación directa.** En R:

```r
install.packages(c("MASS", "readxl", "dplyr", "VGAM", "ggplot2", "DescTools"))
```

### 3. Ubicar las bases de datos

Cree una carpeta llamada `data` dentro de la carpeta raíz del repositorio y copie ahí los tres archivos con sus nombres exactos:

```text
.
├── data/
│   ├── MOD1024mayor18F.xlsx
│   ├── MOD1015mayor18F.xlsx
│   └── MOD1624mayor18F.xlsx
└── scripts/
```

### 4. Fijar el directorio de trabajo

Los scripts leen las bases con rutas relativas (`data/...`), así que R debe estar trabajando en la carpeta raíz del repositorio. En R o RStudio:

```r
setwd("C:/ruta/a/Mortalidad")   # reemplace por la ruta donde descargó el repositorio
getwd()                          # debe mostrar la carpeta raíz del repositorio
```

Desde una terminal basta con abrirla en la carpeta raíz.

### 5. Ejecutar los modelos

**Todos los scripts a la vez.** En R:

```r
source("scripts/00_ejecutar_todo.R")
```

o desde una terminal:

```sh
Rscript scripts/00_ejecutar_todo.R
```

El script verifica que estén las tres bases y ejecuta los 18 modelos, uno por uno, en este orden: 2010–2024, 2010–2015 y 2016–2024. Toma unos 3 minutos. Al terminar muestra `Ejecución completa` y deja:

| Carpeta | Contenido |
|---|---|
| `outputs/logs/` | Un archivo `.log` por script con las tablas de IDR (IC 95 % y valor p), los resúmenes de los modelos, el AIC y el pseudo-R²; y `resumen_ejecucion.csv` con el estado de cada script (0 = correcto) |
| `outputs/figures/` | Cuatro PDF por script: histogramas y forest plots, y gráficos de diagnóstico |

**Un solo script.** Abra el script en RStudio y ejecútelo completo (*Source*), o en R:

```r
source("scripts/2010_2024/bn_PM25_2010_2024.R", echo = TRUE)
```

Los resultados aparecen en la consola y los gráficos en el panel de gráficos. Los scripts son independientes entre sí y pueden ejecutarse en cualquier orden.

### 6. Comprobar la ejecución

- `outputs/logs/resumen_ejecucion.csv` tiene `estado = 0` en las 18 filas.
- En cada `.log`, todos los modelos muestran `Convergió: TRUE`.
- `outputs/figures/` contiene 72 PDF.
