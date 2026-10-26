##==============================================================================
# Ejecuta un script de modelación en una sesión no interactiva y guarda cada
# dispositivo gráfico que abre el script en un PDF numerado de outputs/figures/.
#
# Uso (desde la raíz del repositorio):
#   Rscript R/ejecutar_script.R scripts/2010_2024/bn_PM25_2010_2024.R
#
# El script se evalúa con source(print.eval = TRUE), que imprime los valores
# visibles igual que una ejecución con Rscript o en la consola de RStudio.
##==============================================================================

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1 || !file.exists(args[1])) {
  stop("Indique la ruta de un script existente, relativa a la raíz del repositorio.")
}
script <- args[1]
id_script <- tools::file_path_sans_ext(basename(script))

dir_figuras <- file.path("outputs", "figures")
dir.create(dir_figuras, recursive = TRUE, showWarnings = FALSE)

# Cada vez que el script abre un dispositivo (primer gráfico o gráfico posterior
# a dev.off()) se crea un PDF nuevo en lugar de sobrescribir Rplots.pdf.
local({
  n_dispositivo <- 0L
  options(device = function(...) {
    n_dispositivo <<- n_dispositivo + 1L
    grDevices::pdf(file.path(dir_figuras, sprintf("%s_%02d.pdf", id_script, n_dispositivo)),
                   width = 11, height = 8.5)
  })
})

cat("Script:", script, "\n")
cat("Inicio:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n\n")
source(script, echo = FALSE, print.eval = TRUE, encoding = "UTF-8")
cat("\nFin:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
