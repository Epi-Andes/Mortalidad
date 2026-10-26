##==============================================================================
# Ejecuta los 18 scripts de modelación (3 periodos x 6 contaminantes), cada uno
# en una sesión de R independiente, y guarda su salida.
#
# Uso, con el directorio de trabajo en la raíz del repositorio:
#   Rscript scripts/00_ejecutar_todo.R
# o desde R / RStudio:
#   source("scripts/00_ejecutar_todo.R")
#
# Entradas: data/MOD1024mayor18F.xlsx, data/MOD1015mayor18F.xlsx y
#           data/MOD1624mayor18F.xlsx
# Salidas:  outputs/logs/<script>.log         salida de consola de cada script
#           outputs/figures/<script>_NN.pdf   gráficos de cada script
#           outputs/logs/resumen_ejecucion.csv
#
# Si se llama con la ruta de un script como argumento, ejecuta solo ese script
# (así lo invoca el bucle principal para cada uno de los 18):
#   Rscript scripts/00_ejecutar_todo.R scripts/2010_2024/bn_PM25_2010_2024.R
##==============================================================================

if (!dir.exists("scripts") || !dir.exists(file.path("scripts", "2010_2024"))) {
  stop("Fije el directorio de trabajo en la raíz del repositorio antes de ejecutar este script.")
}

dir_logs    <- file.path("outputs", "logs")
dir_figuras <- file.path("outputs", "figures")
dir.create(dir_logs, recursive = TRUE, showWarnings = FALSE)
dir.create(dir_figuras, recursive = TRUE, showWarnings = FALSE)

args <- commandArgs(trailingOnly = TRUE)

if (length(args) == 1) {
  # Ejecución de un solo script: cada dispositivo gráfico que abre el script
  # (primer gráfico o gráfico posterior a dev.off()) se guarda en un PDF numerado.
  script    <- args[1]
  id_script <- tools::file_path_sans_ext(basename(script))
  n_dispositivo <- 0L
  options(device = function(...) {
    n_dispositivo <<- n_dispositivo + 1L
    grDevices::pdf(file.path(dir_figuras, sprintf("%s_%02d.pdf", id_script, n_dispositivo)),
                   width = 11, height = 8.5)
  })
  source(script, echo = FALSE, print.eval = TRUE, encoding = "UTF-8")

} else {
  # Ejecución de los 18 scripts
  bases <- file.path("data", c("MOD1024mayor18F.xlsx", "MOD1015mayor18F.xlsx", "MOD1624mayor18F.xlsx"))
  faltantes <- bases[!file.exists(bases)]
  if (length(faltantes) > 0) {
    stop("Faltan bases de datos: ", paste(faltantes, collapse = ", "),
         ". Ver la sección Datos del README.")
  }

  periodos      <- c("2010_2024", "2010_2015", "2016_2024")
  contaminantes <- c("PM25", "PM10", "NO2", "OZONO", "SO2", "CO")
  scripts <- file.path("scripts", rep(periodos, each = length(contaminantes)),
                       sprintf("bn_%s_%s.R", contaminantes, rep(periodos, each = length(contaminantes))))
  stopifnot(all(file.exists(scripts)))

  rscript <- file.path(R.home("bin"), "Rscript")
  resumen <- data.frame(script = scripts, estado = NA_integer_, segundos = NA_real_)

  for (i in seq_along(scripts)) {
    id_script <- tools::file_path_sans_ext(basename(scripts[i]))
    unlink(Sys.glob(file.path(dir_figuras, paste0(id_script, "_*.pdf"))))
    cat(sprintf("[%2d/%d] %s ... ", i, length(scripts), scripts[i]))
    inicio <- Sys.time()
    salida <- suppressWarnings(system2(rscript,
                                       c(shQuote("scripts/00_ejecutar_todo.R"), shQuote(scripts[i])),
                                       stdout = TRUE, stderr = TRUE))
    estado <- attr(salida, "status")
    resumen$estado[i]   <- if (is.null(estado)) 0L else as.integer(estado)
    resumen$segundos[i] <- round(as.numeric(difftime(Sys.time(), inicio, units = "secs")), 1)
    writeLines(salida, file.path(dir_logs, paste0(id_script, ".log")), useBytes = TRUE)
    cat(if (resumen$estado[i] == 0) "ok" else "ERROR", sprintf("(%.1f s)\n", resumen$segundos[i]))
  }

  write.csv(resumen, file.path(dir_logs, "resumen_ejecucion.csv"), row.names = FALSE)

  if (any(resumen$estado != 0)) {
    stop("Scripts con error: ", paste(resumen$script[resumen$estado != 0], collapse = ", "),
         ". Revise outputs/logs/.")
  }
  cat("\nEjecución completa. Resultados en outputs/logs/ y gráficos en outputs/figures/.\n")
}
