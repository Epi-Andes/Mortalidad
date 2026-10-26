##==============================================================================
# Producto 1.3. Contaminación del aire y mortalidad en Bogotá
# Actividad 1.2, proyecto Breathe Cities y SDS 2026. EpiAndes, Universidad de los Andes
#
# Script:     scripts/2010_2024/bn_NO2_2010_2024.R
# Propósito:  modelos de regresión binomial negativa de la mortalidad natural,
#             circulatoria y respiratoria por sector censal según terciles de
#             NO2, ajustados por sexo, edad, terciles del IPM y filtro espacial (ESF).
# Periodo:    2010-2024, sin 2020 ni 2021.
# Exposición: NO2/5 (incrementos de 5 µg/m³), agrupada en terciles.
# Desenlaces: total_natural, total_circulatoria y total_respiratoria, con
#             offset(log(MAYORES_20)).
# Entrada:    data/MOD1024mayor18F.xlsx
# Salidas:    tablas IDR, AIC y pseudo-R² impresas en consola; forest plots
#             e histogramas. scripts/00_ejecutar_todo.R guarda la consola en
#             outputs/logs/ y los gráficos en outputs/figures/.
# Ejecución:  desde la raíz del repositorio (ver README.md).
#
# Observaciones:
# - Las etiquetas de los forest plots se escriben a mano y no siguen el
#   orden de los coeficientes cuando el modelo incluye filtro espacial.
#   Las tablas IDR impresas usan los nombres reales de los coeficientes.
# - M14 (respiratoria, estratificado) usa sfilt_res_PM25 y no sfilt_res_NO2.
# - Las etiquetas de los forest plots de M13 y M15 corresponden a los
#   terciles de PM10, no a los de NO2.
# - AIC y pseudo-R² de mod11, mod12 y mod14 corresponden solo al último
#   estrato del bucle (tercil 3 del IPM).
# - Ver docs/reproducibility.md para el detalle de estas observaciones.
#
# Autora: Astrid Herrera, PhD. Profesores: Laura A. Rodríguez, Víctor Herrera
# y Diana Marín.
# Referencia metodológica: Marín et al. Cad Saúde Pública 2025;41(4):e00071024.
# doi:10.1590/0102-311XEN071024
# Las tasas bayesianas se estimaron en Stata (mepoisson); ese procedimiento no
# forma parte de este script.
# Nombre original: TercilesIPM_Model_ RBNIN_19_8_2026_NO2_sin202021deaths_Circ_resFp_2010_2024may18_ENV_26_8_2026.R
##==============================================================================

library(MASS)       # glm.nb
library(readxl)
library(dplyr)
library(VGAM)       # VGAM::AIC
library(ggplot2)
library(DescTools)  # PseudoR2

###-----------------------------------------------------------------------------
# Carga de datos (ruta relativa a la raíz del repositorio)
###-----------------------------------------------------------------------------
bdf <- readxl::read_excel(file.path("data", "MOD1024mayor18F.xlsx"))

# Las bases entregadas ya traen STP27_PERS y MAYORES_20; el renombrado solo
# actúa sobre versiones anteriores de la base con los nombres originales.
bdf <- bdf %>%
  rename(any_of(c(STP27_PERS = "STP27_PERS.x", MAYORES_20 = "MAYORES_20AÑOS")))

# Terciles de PM2.5 y covariables binarias de sexo (>= 45 % hombres) y edad
# (>= 20 % de 60 años y más). Los terciles se recalculan más adelante.
bdf$PM25_c  <- bdf$PM2.5/5

###-----------------------------------------------------------------------------
bdf$PM25_q5 <- cut(bdf$PM25_c,
                   breaks = unique(quantile(bdf$PM25_c, probs = seq(0, 1, 1/3), na.rm = TRUE)),
                   include.lowest = TRUE)

###-----------------------------------------------------------------------------
table(bdf$PM25_q5)

bdf$male_cat <- ifelse(bdf$prop_male >= 0.45, 1, 0)
bdf$age60_cat2 <- ifelse(bdf$prop_age60 >= 0.20, 1, 0)

###-----------------------------------------------------------------------------
# Agrupaciones del estrato socioeconómico (escenarios A, B, C y D); no se
# usan en los modelos de este script
###-----------------------------------------------------------------------------

bdf<- bdf %>%
  mutate(estrato_grupoA = case_when(
    va1_estrato %in% c(1, 2) ~ "Bajo",
    va1_estrato %in% c(3, 4) ~ "Medio",
    va1_estrato %in% c(5, 6) ~ "Alto",
  ),
  estrato_grupoB= case_when(
    va1_estrato %in% c(1, 2, 3) ~ "Bajo",
    va1_estrato %in% c(4, 5, 6) ~ "Alto",
  ),
  estrato_grupoC = case_when(
    va1_estrato %in% c(1, 2, 3, 4) ~ "NoAlto",
    va1_estrato %in% c(5, 6) ~ "Alto",
  ),
  estrato_grupoD = case_when(
    va1_estrato %in% c(1, 2) ~ "Bajo",
    va1_estrato %in% c(5, 6) ~ "Alto",
  )
  )

bdf$estrato_grupoA <- relevel(factor(bdf$estrato_grupoA), ref = "Alto")
bdf$estrato_grupoB<- relevel(factor(bdf$estrato_grupoB), ref = "Alto")
bdf$estrato_grupoC <- relevel(factor(bdf$estrato_grupoC), ref = "Alto")
bdf$estrato_grupoD <- relevel(factor(bdf$estrato_grupoD), ref = "Alto")

table(bdf$estrato_grupoA)
table(bdf$estrato_grupoB)
table(bdf$estrato_grupoC)
table(bdf$estrato_grupoD)

bdf$estrato_grupoB<- factor(bdf$estrato_grupoB)
bdf$age60_cat2 <- factor(bdf$age60_cat2)
bdf$male_cat <- factor(bdf$male_cat)

###-----------------------------------------------------------------------------
# Tasas crudas por 10.000, exposición escalada y terciles
###-----------------------------------------------------------------------------
bdf$tasa_cruda <- (bdf$total_natural / bdf$MAYORES_20) * 10000
bdf$tasa_crudaC <- (bdf$total_circulatoria / bdf$MAYORES_20) * 10000
bdf$tasa_crudaR <- (bdf$total_respiratoria / bdf$MAYORES_20) * 10000

bdf$PM25_c  <- bdf$PM2.5/5
bdf$PM10_c  <- bdf$PM10/10
bdf$NO2_c  <- bdf$NO2/5
bdf$OZONO_c  <- bdf$OZONO/10
bdf$SO2_c  <- bdf$SO2/5
bdf$CO_c  <- bdf$CO/5

bdf$PM25_q5 <- cut(bdf$PM25_c, breaks = unique(quantile(bdf$PM25_c, probs = seq(0, 1, 1/3), na.rm = TRUE)),
                   include.lowest = TRUE)
bdf$PM10_q5 <- cut(bdf$PM10_c, breaks = unique(quantile(bdf$PM10_c, probs = seq(0, 1, 1/3), na.rm = TRUE)),
                   include.lowest = TRUE)
bdf$NO2_q5 <- cut(bdf$NO2_c, breaks = unique(quantile(bdf$NO2_c, probs = seq(0, 1, 1/3), na.rm = TRUE)),
                  include.lowest = TRUE)
bdf$OZONO_q5 <- cut(bdf$OZONO_c, breaks = unique(quantile(bdf$OZONO_c, probs = seq(0, 1, 1/3), na.rm = TRUE)),
                    include.lowest = TRUE)
bdf$SO2_q5 <- cut(bdf$SO2_c, breaks = unique(quantile(bdf$SO2_c, probs = seq(0, 1, 1/3), na.rm = TRUE)),
                  include.lowest = TRUE)
bdf$CO_q5 <- cut(bdf$CO_c, breaks = unique(quantile(bdf$CO_c, probs = seq(0, 1, 1/3), na.rm = TRUE)),
                 include.lowest = TRUE)

levels(bdf$PM25_q5)
levels(bdf$PM10_q5)
levels(bdf$NO2_q5)
levels(bdf$OZONO_q5)
levels(bdf$SO2_q5)
levels(bdf$CO_q5)

###-----------------------------------------------------------------------------

bdf$TERCIPM <- cut(bdf$IPM_PROMEDIO, breaks = unique(quantile(bdf$IPM_PROMEDIO, probs = seq(0, 1, 1/3), na.rm = TRUE)),
                   include.lowest = TRUE)

hist(bdf$IPM_PROMEDIO)
hist(bdf$prop_age60)
hist(bdf$prop_male)
table(bdf$TERCIPM)
###-----------------------------------------------------------------------------
# M9 — Modelo ajustado por terciles del IPM (mortalidad natural)
###-----------------------------------------------------------------------------
M9 <- glm.nb(
  total_natural ~ male_cat  + age60_cat2 + NO2_q5 + TERCIPM + sfilt_nat_NO2 + offset(log(MAYORES_20)),
  data  = bdf,
  maxit = 200
)

cat("Convergió:", M9$converged, "\n")
cat("Theta:    ", round(M9$theta, 4), "\n")
cat("Dev/gl:   ", round(deviance(M9)/df.residual(M9), 3), "\n")
summary(M9)

# ------------------------------------------------------------
# Tabla de IDR con IC 95 % y valor p
# ------------------------------------------------------------
coeff      <- coef(M9)
coeff.95ci <- cbind(coeff, confint(M9))
IDR.95ci   <- round(exp(coeff.95ci), 4)[-1, ]
colnames(IDR.95ci) <- c("IDR", "lower95ci", "upper95ci")

# Agregar p-valores
IDR.95ci <- data.frame(
  IDR.95ci,
  p_valor = round(summary(M9)$coefficients[-1, 4], 4),
  sig     = ifelse(summary(M9)$coefficients[-1, 4] < 0.001, "***",
                   ifelse(summary(M9)$coefficients[-1, 4] < 0.01,  "**",
                          ifelse(summary(M9)$coefficients[-1, 4] < 0.05,  "*",  "")))
)
print(IDR.95ci)

# ------------------------------------------------------------
# Forest plot
# ------------------------------------------------------------
IDR.95ci$label <- c(
  "Sexo (%hombre)",
  "Edad (grupo mayor 60)",
  "NO2_q5(5.93,6.27]",
  "NO2_q5(6.27,7.34]",
  "Filtro espacial",
  "TERCIPM(0.0572,0.11]",
  "TERCIPM(0.11,0.473]"
)

ggplot(IDR.95ci, aes(x = reorder(label, IDR), y = IDR,
                     color = sig %in% c("*","**","***"))) +
  geom_point(size = 3.5) +
  geom_errorbar(aes(ymin = lower95ci, ymax = upper95ci), width = 0.25) +
  geom_hline(yintercept = 1, linetype = "dashed",
             color = "gray40", linewidth = 0.7) +
  coord_flip() +
  scale_y_log10(breaks = c(0.4, 0.6, 0.8, 1.0, 1.2, 1.5)) +
  scale_color_manual(
    values = c("TRUE" = "#d7191c", "FALSE" = "#2c7bb6"),
    labels = c("TRUE" = "p < 0.05",  "FALSE" = "p ≥ 0.05")
  ) +
  labs(
    title    = "IDR con IC 95% — Binomial Negativo",
    subtitle = paste0("natural | n = ",
                      nrow(bdf), " sectores"),
    x        = NULL,
    y        = "IDR (escala logarítmica)",
    color    = "Significancia"
  ) +
  theme_minimal(base_size = 20) +
  theme(
    plot.title       = element_text(face = "bold"),
    panel.grid.minor = element_blank(),
    legend.position  = "bottom"
  )

# ============================================================
# M10 — Interacción entre terciles del IPM y del contaminante (mortalidad natural)
# ============================================================

M10 <- glm.nb(
  total_natural ~  male_cat + age60_cat2 + NO2_q5 + sfilt_nat_NO2 + TERCIPM*NO2_q5 +  offset(log(MAYORES_20)),
  data  = bdf,
  maxit = 200
)

cat("Convergió:", M10$converged, "\n")
cat("Theta:    ", round(M10$theta, 4), "\n")
cat("Dev/gl:   ", round(deviance(M10)/df.residual(M10), 3), "\n")
summary(M10)

# ------------------------------------------------------------
# Tabla de IDR con IC 95 % y valor p
# ------------------------------------------------------------
coeff      <- coef(M10)
coeff.95ci <- cbind(coeff, confint(M10))
IDR.95ci   <- round(exp(coeff.95ci), 4)[-1, ]
colnames(IDR.95ci) <- c("IDR", "lower95ci", "upper95ci")

# Agregar p-valores
IDR.95ci <- data.frame(
  IDR.95ci,
  p_valor = round(summary(M10)$coefficients[-1, 4], 4),
  sig     = ifelse(summary(M10)$coefficients[-1, 4] < 0.001, "***",
                   ifelse(summary(M10)$coefficients[-1, 4] < 0.01,  "**",
                          ifelse(summary(M10)$coefficients[-1, 4] < 0.05,  "*",  "")))
)
print(IDR.95ci)

# ============================================================
# M11 — Modelos estratificados por terciles del IPM (mortalidad natural)
# ============================================================

bdf$male_cat <- ifelse(bdf$prop_male >= 0.45, 1, 0)
bdf$age60_cat2 <- ifelse(bdf$prop_age60 >= 0.20, 1, 0)

bdf$TERCIPM<- factor(bdf$TERCIPM)
bdf$age60_cat2 <- factor(bdf$age60_cat2)

niveles_estratos    <- levels(bdf$TERCIPM)

table(bdf$TERCIPM)
niveles_estratos    <- levels(bdf$TERCIPM)
M11_estratos    <- list()
resultados_PM2.5 <- list()
for (nivel in niveles_estratos) {

  sub <- bdf[bdf$TERCIPM== nivel, ]
  cat(sprintf("\n--- Estrato IPM: %s  (n = %d) ---\n", nivel, nrow(sub)))

  mod11 <- glm.nb(
    total_natural ~ male_cat  + age60_cat2 + NO2_q5 + sfilt_nat_NO2 + offset(log(MAYORES_20)) ,
    data  = sub,
    maxit = 200
  )

  cat("Convergió:", mod11$converged,
      "| Theta:", round(mod11$theta, 4),
      "| Dev/gl:", round(deviance(mod11)/df.residual(mod11), 3), "\n")

  M11_estratos[[nivel]] <- mod11

  # IDR completo por estrato
  coeff      <- coef(mod11)
  coeff.95ci <- cbind(coeff, confint(mod11))
  IDR.95ci   <- round(exp(coeff.95ci), 4)[-1, ]
  colnames(IDR.95ci) <- c("IDR", "lower95ci", "upper95ci")
  IDR.95ci <- data.frame(
    IDR.95ci,
    p_valor = round(summary(mod11)$coefficients[-1, 4], 4),
    sig     = ifelse(summary(mod11)$coefficients[-1, 4] < 0.001, "***",
                     ifelse(summary(mod11)$coefficients[-1, 4] < 0.01,  "**",
                            ifelse(summary(mod11)$coefficients[-1, 4] < 0.05,  "*", "")))
  )
  cat(sprintf("\n===== TABLA IDR — IPM: %s =====\n", nivel))
  print(IDR.95ci)
}

# ============================================================
# M12 — Modelos estratificados por terciles del IPM (mortalidad circulatoria)
# ============================================================

table(bdf$TERCIPM)
niveles_estratos    <- levels(bdf$TERCIPM)
M12_estratos    <- list()
resultados_PM2.5 <- list()
for (nivel in niveles_estratos) {

  sub <- bdf[bdf$TERCIPM== nivel, ]
  cat(sprintf("\n--- Estrato IPM: %s  (n = %d) ---\n", nivel, nrow(sub)))

  mod12 <- glm.nb(
    total_circulatoria ~ male_cat  + age60_cat2 + NO2_q5 + sfilt_cir_NO2 + offset(log(MAYORES_20)) ,
    data  = sub,
    maxit = 200
  )

  cat("Convergió:", mod12$converged,
      "| Theta:", round(mod12$theta, 4),
      "| Dev/gl:", round(deviance(mod12)/df.residual(mod12), 3), "\n")

  M12_estratos[[nivel]] <- mod12

  # IDR completo por estrato
  coeff      <- coef(mod12)
  coeff.95ci <- cbind(coeff, confint(mod12))
  IDR.95ci   <- round(exp(coeff.95ci), 4)[-1, ]
  colnames(IDR.95ci) <- c("IDR", "lower95ci", "upper95ci")
  IDR.95ci <- data.frame(
    IDR.95ci,
    p_valor = round(summary(mod12)$coefficients[-1, 4], 4),
    sig     = ifelse(summary(mod12)$coefficients[-1, 4] < 0.001, "***",
                     ifelse(summary(mod12)$coefficients[-1, 4] < 0.01,  "**",
                            ifelse(summary(mod12)$coefficients[-1, 4] < 0.05,  "*", "")))
  )
  cat(sprintf("\n===== TABLA IDR — IPM: %s =====\n", nivel))
  print(IDR.95ci)
}

# ============================================================
# M13 — Modelo ajustado por terciles del IPM (mortalidad circulatoria)
# ============================================================

M13 <- glm.nb(
  total_circulatoria ~ male_cat  + age60_cat2 + NO2_q5 + TERCIPM+ sfilt_cir_NO2 + offset(log(MAYORES_20)),
  data  = bdf,
  maxit = 200
)

cat("Convergió:", M13$converged, "\n")
cat("Theta:    ", round(M13$theta, 4), "\n")
cat("Dev/gl:   ", round(deviance(M13)/df.residual(M13), 3), "\n")
summary(M13)

# ------------------------------------------------------------
# Tabla de IDR con IC 95 % y valor p
# ------------------------------------------------------------
coeff      <- coef(M13)
coeff.95ci <- cbind(coeff, confint(M13))
IDR.95ci   <- round(exp(coeff.95ci), 4)[-1, ]
colnames(IDR.95ci) <- c("IDR", "lower95ci", "upper95ci")

# Agregar p-valores
IDR.95ci <- data.frame(
  IDR.95ci,
  p_valor = round(summary(M13)$coefficients[-1, 4], 4),
  sig     = ifelse(summary(M13)$coefficients[-1, 4] < 0.001, "***",
                   ifelse(summary(M13)$coefficients[-1, 4] < 0.01,  "**",
                          ifelse(summary(M13)$coefficients[-1, 4] < 0.05,  "*",  "")))
)
print(IDR.95ci)

# ------------------------------------------------------------
# Forest plot
# ------------------------------------------------------------
IDR.95ci$label <- c(
  "Sexo (%hombre)",
  "Edad (grupo mayor 60)",
  "NO2_q5(3.68,4.27]",
  "NO2_q5(4.27,6.74]",
  "Filtro espacial",
  "TERCIPM(0.0572,0.11]",
  "TERCIPM(0.11,0.473]"
)

ggplot(IDR.95ci, aes(x = reorder(label, IDR), y = IDR,
                     color = sig %in% c("*","**","***"))) +
  geom_point(size = 3.5) +
  geom_errorbar(aes(ymin = lower95ci, ymax = upper95ci), width = 0.25) +
  geom_hline(yintercept = 1, linetype = "dashed",
             color = "gray40", linewidth = 0.7) +
  coord_flip() +
  scale_y_log10(breaks = c(0.4, 0.6, 0.8, 1.0, 1.2, 1.5)) +
  scale_color_manual(
    values = c("TRUE" = "#d7191c", "FALSE" = "#2c7bb6"),
    labels = c("TRUE" = "p < 0.05",  "FALSE" = "p ≥ 0.05")
  ) +
  labs(
    title    = "IDR con IC 95% — Binomial Negativo",
    subtitle = paste0("Circulatoria | n = ",
                      nrow(bdf), " sectores"),
    x        = NULL,
    y        = "IDR (escala logarítmica)",
    color    = "Significancia"
  ) +
  theme_minimal(base_size = 20) +
  theme(
    plot.title       = element_text(face = "bold"),
    panel.grid.minor = element_blank(),
    legend.position  = "bottom"
  )

# ============================================================
# M14 — Modelos estratificados por terciles del IPM (mortalidad respiratoria)
# ============================================================

table(bdf$TERCIPM)
niveles_estratos    <- levels(bdf$TERCIPM)
M14_estratos    <- list()
resultados_PM2.5 <- list()

for (nivel in niveles_estratos) {

  sub <- droplevels(bdf[bdf$TERCIPM== nivel, ])
  cat(sprintf("\n--- Estrato IPM: %s  (n = %d) ---\n", nivel, nrow(sub)))

  # NOTA: usa sfilt_res_PM25 y no sfilt_res_NO2 (ver docs/reproducibility.md)
  mod14 <- glm.nb(
    total_respiratoria ~ male_cat + age60_cat2 + NO2_q5 + sfilt_res_PM25 +
      offset(log(MAYORES_20)),
    data  = sub,
    maxit = 200
  )

  cat("Convergió:", mod14$converged,
      "| Theta:", round(mod14$theta, 4),
      "| Dev/gl:", round(deviance(mod14)/df.residual(mod14), 3), "\n")

  M14_estratos[[nivel]] <- mod14

  # Coeficientes que SÍ fueron estimados por el modelo (excluye aliased/NA)
  s <- summary(mod14)$coefficients
  nombres_validos <- setdiff(rownames(s), "(Intercept)")

  if (length(nombres_validos) < length(coef(mod14)) - 1) {
    cat("⚠ Aviso: hay coeficientes no estimables (aliased) en este estrato:\n")
    print(setdiff(names(coef(mod14))[-1], nombres_validos))
  }

  coeff      <- coef(mod14)[nombres_validos]
  ci         <- confint(mod14)[nombres_validos, , drop = FALSE]
  coeff.95ci <- cbind(coeff, ci)
  IDR.95ci   <- round(exp(coeff.95ci), 4)
  colnames(IDR.95ci) <- c("IDR", "lower95ci", "upper95ci")

  IDR.95ci <- data.frame(
    IDR.95ci,
    p_valor = round(s[nombres_validos, 4], 4),
    sig     = ifelse(s[nombres_validos, 4] < 0.001, "***",
                     ifelse(s[nombres_validos, 4] < 0.01,  "**",
                            ifelse(s[nombres_validos, 4] < 0.05,  "*", "")))
  )

  cat(sprintf("\n===== TABLA IDR — IPM: %s =====\n", nivel))
  print(IDR.95ci)
}

# ============================================================
# M15 — Modelo ajustado por terciles del IPM (mortalidad respiratoria)
# ============================================================

M15 <- glm.nb(
  total_respiratoria ~ male_cat  + age60_cat2 + NO2_q5 + TERCIPM+ sfilt_res_NO2 + offset(log(MAYORES_20)),
  data  = bdf,
  maxit = 200
)

cat("Convergió:", M15$converged, "\n")
cat("Theta:    ", round(M15$theta, 4), "\n")
cat("Dev/gl:   ", round(deviance(M15)/df.residual(M15), 3), "\n")
summary(M15)

# ------------------------------------------------------------
# Tabla de IDR con IC 95 % y valor p
# ------------------------------------------------------------
coeff      <- coef(M15)
coeff.95ci <- cbind(coeff, confint(M15))
IDR.95ci   <- round(exp(coeff.95ci), 4)[-1, ]
colnames(IDR.95ci) <- c("IDR", "lower95ci", "upper95ci")

# Agregar p-valores
IDR.95ci <- data.frame(
  IDR.95ci,
  p_valor = round(summary(M15)$coefficients[-1, 4], 4),
  sig     = ifelse(summary(M15)$coefficients[-1, 4] < 0.001, "***",
                   ifelse(summary(M15)$coefficients[-1, 4] < 0.01,  "**",
                          ifelse(summary(M15)$coefficients[-1, 4] < 0.05,  "*",  "")))
)
print(IDR.95ci)

# ------------------------------------------------------------
# Forest plot
# ------------------------------------------------------------
IDR.95ci$label <- c(
  "Sexo (%hombre)",
  "Edad (grupo mayor 60)",
  "NO2_q5(3.68,4.27]",
  "NO2_q5(4.27,6.74]",
  "Filtro espacial",
  "TERCIPM(0.0572,0.11]",
  "TERCIPM(0.11,0.473]"
)

ggplot(IDR.95ci, aes(x = reorder(label, IDR), y = IDR,
                     color = sig %in% c("*","**","***"))) +
  geom_point(size = 3.5) +
  geom_errorbar(aes(ymin = lower95ci, ymax = upper95ci), width = 0.25) +
  geom_hline(yintercept = 1, linetype = "dashed",
             color = "gray40", linewidth = 0.7) +
  coord_flip() +
  scale_y_log10(breaks = c(0.4, 0.6, 0.8, 1.0, 1.2, 1.5)) +
  scale_color_manual(
    values = c("TRUE" = "#d7191c", "FALSE" = "#2c7bb6"),
    labels = c("TRUE" = "p < 0.05",  "FALSE" = "p ≥ 0.05")
  ) +
  labs(
    title    = "IDR con IC 95% — Binomial Negativo",
    subtitle = paste0("Respiratoria | n = ",
                      nrow(bdf), " sectores"),
    x        = NULL,
    y        = "IDR (escala logarítmica)",
    color    = "Significancia"
  ) +
  theme_minimal(base_size = 20) +
  theme(
    plot.title       = element_text(face = "bold"),
    panel.grid.minor = element_blank(),
    legend.position  = "bottom"
  )

###-----------------------------------------------------------------------------

# AIC. mod11, mod12 y mod14 corresponden al último estrato del bucle
# (tercil 3 del IPM).
VGAM::AIC(M9, mod11,  mod12, M13, mod14, M15)
# M10 no se incluye en la comparación (nota original: "no convergue el Modelo 10").
###-----------------------------------------------------------------------------

# Gráficos de diagnóstico de M9, M13 y M15 (residuos, Q-Q, escala-localización
# y leverage)
dev.off()
par(mfrow = c(2, 2), mar = c(3, 3, 2, 1), mgp = c(2, 0.7, 0))
plot(M9)

dev.off()
par(mfrow = c(2, 2), mar = c(3, 3, 2, 1), mgp = c(2, 0.7, 0))
plot(M13)

dev.off()
par(mfrow = c(2, 2), mar = c(3, 3, 2, 1), mgp = c(2, 0.7, 0))
plot(M15)

# Bondad de ajuste: pseudo-R² de McFadden y Nagelkerke (mod11, mod12 y
# mod14: último estrato del bucle)

PseudoR2(M9, c("McFadden","Nagelkerke"))
PseudoR2(M10, c("McFadden","Nagelkerke"))
PseudoR2(mod11, c("McFadden","Nagelkerke"))
PseudoR2(mod12, c("McFadden","Nagelkerke"))
PseudoR2(M13, c("McFadden","Nagelkerke"))
PseudoR2(mod14, c("McFadden","Nagelkerke"))
PseudoR2(M15, c("McFadden","Nagelkerke"))
