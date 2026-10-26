##==============================================================================
# Ejecuta los 18 scripts de modelación (3 periodos x 6 contaminantes), cada uno
# en una sesión de R independiente.
#
# Uso (desde la raíz del repositorio):
#   Rscript scripts/00_ejecutar_todo.R
# o, en RStudio con el proyecto Mortalidad.Rproj abierto:
#   source("scripts/00_ejecutar_todo.R")
#
# Entradas: data/MOD1024mayor18F.xlsx, data/MOD1015mayor18F.xlsx y
#           data/MOD1624mayor18F.xlsx
# Salidas:  outputs/logs/<script>.log        salida de consola de cada script
#           outputs/figures/<script>_NN.pdf  gráficos de cada script
#           outputs/logs/resumen_ejecucion.csv
##==============================================================================

if (!file.exists("Mortalidad.Rproj")) {
  stop("Ejecute este script desde la raíz del repositorio.")
}

datos <- file.path("data", c("MOD1024mayor18F.xlsx", "MOD1015mayor18F.xlsx", "MOD1624mayor18F.xlsx"))
faltantes <- datos[!file.exists(datos)]
if (length(faltantes) > 0) {
  stop("Faltan bases de datos de entrada: ", paste(faltantes, collapse = ", "),
       ". Ver data/README.md.")
}

periodos <- c("2010_2024", "2010_2015", "2016_2024")
contaminantes <- c("PM25", "PM10", "NO2", "OZONO", "SO2", "CO")
scripts <- file.path("scripts", rep(periodos, each = length(contaminantes)),
                     sprintf("bn_%s_%s.R", contaminantes, rep(periodos, each = length(contaminantes))))
stopifnot(all(file.exists(scripts)))

dir_logs <- file.path("outputs", "logs")
dir.create(dir_logs, recursive = TRUE, showWarnings = FALSE)
dir.create(file.path("outputs", "figures"), recursive = TRUE, showWarnings = FALSE)

rscript <- file.path(R.home("bin"), "Rscript")
resumen <- data.frame(script = scripts, estado = NA_integer_, segundos = NA_real_)

for (i in seq_along(scripts)) {
  id_script <- tools::file_path_sans_ext(basename(scripts[i]))
  unlink(Sys.glob(file.path("outputs", "figures", paste0(id_script, "_*.pdf"))))
  cat(sprintf("[%2d/%d] %s ... ", i, length(scripts), scripts[i]))
  inicio <- Sys.time()
  salida <- suppressWarnings(system2(rscript, c("R/ejecutar_script.R", shQuote(scripts[i])),
                                     stdout = TRUE, stderr = TRUE))
  estado <- attr(salida, "status")
  resumen$estado[i] <- if (is.null(estado)) 0L else as.integer(estado)
  resumen$segundos[i] <- round(as.numeric(difftime(Sys.time(), inicio, units = "secs")), 1)
  writeLines(salida, file.path(dir_logs, paste0(id_script, ".log")), useBytes = TRUE)
  cat(if (resumen$estado[i] == 0) "ok" else "ERROR", sprintf("(%.1f s)\n", resumen$segundos[i]))
}

write.csv(resumen, file.path(dir_logs, "resumen_ejecucion.csv"), row.names = FALSE)

if (any(resumen$estado != 0)) {
  stop("Scripts con error: ", paste(resumen$script[resumen$estado != 0], collapse = ", "),
       ". Revise outputs/logs/.")
}
cat("\nEjecución completa. Registros en outputs/logs/ y gráficos en outputs/figures/.\n")
