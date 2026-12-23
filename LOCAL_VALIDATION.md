# Validação local detalhada do agriSoilHealth 1.0.0

> **Historical record (marked 2026-12-22).** This document describes the
> 1.0.0 local validation protocol (expected state: 122 exports, 11
> vignettes, version 1.0.0). The procedure remains usable; the
> expected-state numbers are superseded as it stood then. Counts,
> versions and validation claims below are not the current state of the
> package (135 exports, 12 vignettes, development version in
> `DESCRIPTION`); see `RELEASE_STATUS.md` for the executed current
> numbers. Kept for provenance; excluded from the built tarball.

## 1. Finalidade

Este protocolo transforma a fonte consolidada do `agriSoilHealth` 1.0.0
em uma release local auditável. O objetivo não é apenas verificar se o
pacote instala. A validação deve demonstrar, sobre o mesmo estado
imutável da fonte, que:

1.  a estrutura do pacote está íntegra;
2.  todo código R e todos os testes são sintaticamente válidos;
3.  os datasets didáticos congelados não foram alterados;
4.  a API pública 1.0.0 permanece completa;
5.  os testes unitários e de integração passam;
6.  controles numéricos determinísticos passam;
7.  vinhetas e relatórios são renderizados;
8.  dependências opcionais são exercitadas quando instaladas;
9.  o pacote é construído por `R CMD build`;
10. `R CMD check --as-cran` é executado sobre exatamente o tarball
    produzido;
11. esse mesmo tarball é reinstalado em biblioteca limpa e retestado;
12. o SHA-256 do tarball validado é registrado e usado como
    identificador da release.

O arquivo TAR.GZ distribuído antes desse processo é um **source archive
determinístico**. O tarball que deve ser tratado como release validada é
somente aquele produzido localmente por `R CMD build` e aprovado pelos
gates abaixo.

------------------------------------------------------------------------

## 2. Estado esperado da versão 1.0.0

A fonte consolidada deve apresentar, antes do build:

- `Version: 1.0.0` em `DESCRIPTION`;
- 122 símbolos exportados no `NAMESPACE`;
- 24 arquivos `.R` em `R/`;
- 72 arquivos `test-*.R` e 5 arquivos auxiliares em `tests/testthat/`;
- 11 vinhetas progressivas em `vignettes/`;
- sete datasets didáticos congelados em `inst/extdata/`;
- `inst/extdata/DATASET_MANIFEST_SHA256.txt`;
- `tools/validate_static.py`;
- `tools/preflight_release.R`;
- `tools/numerical_smoke.R`;
- `tools/verify_datasets.R`;
- `VERSION_1.0.0_IMPLEMENTATION.md`;
- `RELEASE_CHECKLIST.md`;
- `NUMERICAL_VALIDATION.md`;
- `API_STABILITY.md`;
- `REPRODUCIBILITY.md`.

As contagens acima são gates de consolidação. Se a fonte local diferir,
interrompa o processo e determine se houve alteração intencional ou
corrupção do snapshot.

------------------------------------------------------------------------

## 3. Versões de R a utilizar

O pacote declara:

``` text
Depends: R (>= 4.3.0)
```

Em 29/08/2026, a release corrente do R é 4.6.1. Para a validação
principal, recomenda-se R 4.6.1. Para certificação mais ampla da
compatibilidade declarada, execute adicionalmente:

- uma instalação R 4.3.x para o limite inferior;
- R 4.6.1 como release corrente;
- R-devel como sinal antecipado de compatibilidade futura.

O gate principal da release deve ser completado ao menos em Windows e
Debian/Ubuntu Linux com a release corrente do R. macOS é recomendado
quando houver máquina disponível.

Confirme a instalação:

``` bash
R --version
Rscript --version
```

No R:

``` r

R.version.string
getRversion()
stopifnot(getRversion() >= "4.3.0")
```

------------------------------------------------------------------------

# PARTE A. PREPARAÇÃO NO WINDOWS

## 4. Instalar R e ferramentas de compilação no Windows

Para R 4.6.1, use a release oficial corrente do R. A página oficial de
Rtools indica Rtools 4.5 para R 4.5.0 e posteriores, incluindo as
versões correntes da série 4.6.

Depois da instalação, abra um novo PowerShell e confirme:

``` powershell
R --version
Rscript --version
where.exe R
where.exe Rscript
```

Para verificar ferramentas de compilação:

``` powershell
where.exe make
where.exe gcc
where.exe g++
```

Se `make`, `gcc` ou `g++` não forem encontrados, reinicie a sessão após
instalar Rtools e confira a configuração de PATH recomendada pelo
instalador do Rtools.

Dentro do R, um diagnóstico adicional pode ser feito se `pkgbuild`
estiver instalado:

``` r

install.packages("pkgbuild")
pkgbuild::has_build_tools(debug = TRUE)
```

O retorno esperado é `TRUE`.

------------------------------------------------------------------------

## 5. Criar uma biblioteca R isolada no Windows

No diretório que contém a pasta fonte `agriSoilHealth`, execute:

``` powershell
New-Item -ItemType Directory -Force .\_lib_ash100 | Out-Null
$env:R_LIBS_USER = (Resolve-Path .\_lib_ash100).Path
Rscript -e ".libPaths(); cat('R_LIBS_USER=', Sys.getenv('R_LIBS_USER'), '\n')"
```

Não use uma biblioteca com versões antigas do próprio `agriSoilHealth`
durante o gate principal.

------------------------------------------------------------------------

# PARTE B. PREPARAÇÃO NO DEBIAN/UBUNTU

## 6. Dependências de sistema recomendadas

Em uma máquina Debian/Ubuntu com privilégios administrativos, uma
configuração típica para os backends opcionais espaciais e de
documentação inclui:

``` bash
sudo apt update
sudo apt install -y \
  r-base r-base-dev \
  build-essential gfortran \
  libcurl4-openssl-dev libssl-dev libxml2-dev \
  libgdal-dev libgeos-dev libproj-dev libudunits2-dev \
  libfontconfig1-dev libfreetype6-dev libharfbuzz-dev libfribidi-dev \
  libpng-dev libjpeg-dev libtiff-dev \
  pandoc
```

Se o R fornecido pelo repositório da distribuição for inferior a 4.3.0,
instale uma versão compatível a partir de uma fonte oficial apropriada
antes de prosseguir.

Para PDF, instale adicionalmente uma distribuição LaTeX. Uma opção de
sistema é:

``` bash
sudo apt install -y texlive-latex-base texlive-latex-recommended \
  texlive-latex-extra texlive-fonts-recommended
```

Alternativamente, TinyTeX pode ser usado dentro do ecossistema R.

Confirme bibliotecas do sistema quando o stack espacial apresentar erro:

``` bash
gdal-config --version
proj 2>/dev/null || true
geos-config --version
```

------------------------------------------------------------------------

## 7. Criar biblioteca R isolada no Linux

``` bash
mkdir -p _lib_ash100
export R_LIBS_USER="$(pwd)/_lib_ash100"
Rscript -e '.libPaths(); cat("R_LIBS_USER=", Sys.getenv("R_LIBS_USER"), "\n")'
```

------------------------------------------------------------------------

# PARTE C. INTEGRIDADE DO SNAPSHOT

## 8. Extrair a fonte em diretório novo

Não valide sobre uma pasta que contenha resultados antigos de
build/check.

Estrutura recomendada:

``` text
ash100_validation/
  agriSoilHealth/
  _lib_ash100/
  artifacts/
  logs/
```

Se recebeu o ZIP ou o TAR.GZ determinístico, extraia-o em
`agriSoilHealth/` e não modifique a fonte antes das verificações de
hash.

------------------------------------------------------------------------

## 9. Conferir SHA-256 do source archive recebido

Use o arquivo `agriSoilHealth_1.0.0_SHA256.txt` entregue junto com os
source archives.

### Linux

``` bash
sha256sum agriSoilHealth_1.0.0_source.tar.gz
sha256sum agriSoilHealth_1.0.0_source.zip
```

### Windows PowerShell

``` powershell
Get-FileHash .\agriSoilHealth_1.0.0_source.tar.gz -Algorithm SHA256
Get-FileHash .\agriSoilHealth_1.0.0_source.zip -Algorithm SHA256
```

Os hashes devem coincidir exatamente com o arquivo de checksums
fornecido.

------------------------------------------------------------------------

## 10. Conferir o manifesto dos datasets congelados

Entre em:

``` text
agriSoilHealth/inst/extdata/
```

O arquivo `DATASET_MANIFEST_SHA256.txt` contém os hashes de:

``` text
soilhealth_demo.csv
soilhealth_longitudinal_demo.csv
soilhealth_spatial_demo.csv
soilhealth_biology_demo.csv
soilhealth_plfa_demo.csv
soilhealth_plfa_marker_map.csv
soilhealth_microbiome_demo.csv
```

### Linux

``` bash
cd agriSoilHealth/inst/extdata
sha256sum -c DATASET_MANIFEST_SHA256.txt
cd ../../..
```

Resultado esperado: sete linhas terminando em `OK`.

### Windows PowerShell

A verificação integral é feita automaticamente por
`tools/preflight_release.R`. Para inspeção manual de um arquivo:

``` powershell
Get-FileHash .\agriSoilHealth\inst\extdata\soilhealth_demo.csv -Algorithm SHA256
```

Compare com a linha correspondente de `DATASET_MANIFEST_SHA256.txt`.

### 10.1. Regenerar os datasets a partir de `data-raw/`

O manifesto confirma a integridade dos arquivos distribuídos. A release
1.0.0 acrescenta um gate independente que verifica também se os scripts
geradores reproduzem o mesmo conteúdo científico desses arquivos. A
partir da raiz da fonte:

``` bash
Rscript tools/verify_datasets.R
```

Resultado esperado:

``` text
DATASET REGENERATION VERIFIED
files: 7
```

O script cria um diretório temporário, executa os quatro scripts de
`data-raw/`, gera novamente os sete CSV e compara a estrutura, os
valores categóricos e os valores numéricos com tolerância de `1e-6`
contra `inst/extdata/`. Nada é sobrescrito na árvore do pacote.

Se houver divergência, interrompa a release. Não atualize o manifesto
para mascarar o problema. Primeiro determine se a mudança é intencional,
revise cientificamente os geradores, regenere os dados e somente depois
crie um novo manifesto.

------------------------------------------------------------------------

# PARTE D. DEPENDÊNCIAS R

## 11. Instalar dependências obrigatórias e de validação

No R associado à biblioteca isolada:

``` r

options(repos = c(CRAN = "https://cloud.r-project.org"))

install.packages(c(
  "S7",
  "testthat",
  "knitr",
  "rmarkdown",
  "roxygen2"
))
```

O núcleo do pacote importa somente:

``` text
S7
graphics
stats
utils
```

`graphics`, `stats` e `utils` fazem parte do R base/recommended.

------------------------------------------------------------------------

## 12. Instalar todos os backends opcionais para o gate completo

``` r

install.packages(c(
  "nlme",
  "emmeans",
  "sf",
  "terra",
  "gstat",
  "spdep"
))
```

Confirme:

``` r

pkgs <- c("S7", "testthat", "knitr", "rmarkdown", "nlme", "emmeans",
          "sf", "terra", "gstat", "spdep")

status <- vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)
print(status)
stopifnot(all(status))
```

Para registrar versões:

``` r

vapply(pkgs, function(p) as.character(packageVersion(p)), character(1))
```

Não prossiga para o gate completo se um backend opcional que consta em
`Suggests` não puder ser instalado sem que a causa seja documentada. Um
check parcial pode ser útil para depuração, mas não substitui a
validação completa.

------------------------------------------------------------------------

# PARTE E. PREFLIGHT DA FONTE

## 13. Executar o validador estático Python

Na raiz da fonte:

``` bash
cd agriSoilHealth
python tools/validate_static.py
```

ou:

``` bash
python3 tools/validate_static.py
```

O resultado esperado é:

``` text
STATIC VALIDATION PASSED
```

A linha final informa a contagem real de checks, exports, arquivos R,
testes e vinhetas. Registre essa saída no log da validação.

No PowerShell:

``` powershell
python .\tools\validate_static.py 2>&1 | Tee-Object ..\logs\01_static_validation.log
```

No Linux:

``` bash
python3 tools/validate_static.py 2>&1 | tee ../logs/01_static_validation.log
```

------------------------------------------------------------------------

## 14. Executar o preflight em R

Ainda na raiz da fonte:

``` bash
Rscript tools/preflight_release.R
```

Esse script verifica:

- leitura de `DESCRIPTION` como um único registro DCF;
- versão 1.0.0;
- R \>= 4.3.0;
- parsing dos 24 arquivos R;
- parsing dos arquivos de teste;
- parsing do código R das 11 vinhetas;
- unicidade e contagem da API exportada;
- estrutura dos datasets didáticos;
- hashes SHA-256 do manifesto dos datasets;
- regeneração semântica dos sete datasets a partir de `data-raw/`;
- `SOURCE_MANIFEST_SHA256.txt`, quando já congelado;
- presença das dependências de validação;
- execução do validador estático Python quando Python está disponível.

Resultado obrigatório:

``` text
Preflight completed without failures.
```

As mensagens classificadas como `NOTES` devem ser revisadas. Backend
opcional ausente significa que o gate completo daquele backend ainda não
foi cumprido.

------------------------------------------------------------------------

## 15. Conferir DESCRIPTION manualmente

``` r

d <- read.dcf("DESCRIPTION")
print(d)
stopifnot(nrow(d) == 1L)
stopifnot(d[1, "Package"] == "agriSoilHealth")
stopifnot(d[1, "Version"] == "1.0.0")
stopifnot(grepl("R \\(>= 4\\.3\\.0\\)", d[1, "Depends"]))
```

Confirme também:

``` r

cat(d[1, "Authors@R"], "\n")
cat(d[1, "License"], "\n")
cat(d[1, "Imports"], "\n")
cat(d[1, "Suggests"], "\n")
```

------------------------------------------------------------------------

## 16. Conferir NAMESPACE e documentação

``` r

ns <- readLines("NAMESPACE")
exports <- sub("^export\\((.*)\\)$", "\\1", grep("^export\\(", ns, value = TRUE))
stopifnot(length(exports) == 122L)
stopifnot(!anyDuplicated(exports))
```

Regeneração de documentação é uma verificação de desenvolvimento. Faça
uma cópia ou commit antes, porque `roxygen2` pode reformatar `NAMESPACE`
e `.Rd`.

``` r

roxygen2::roxygenise(".")
```

Depois repita:

``` r

ns2 <- readLines("NAMESPACE")
exports2 <- sub("^export\\((.*)\\)$", "\\1", grep("^export\\(", ns2, value = TRUE))
stopifnot(setequal(exports, exports2))
stopifnot(length(exports2) == 122L)
```

Execute novamente:

``` bash
python tools/validate_static.py
Rscript tools/preflight_release.R
```

Se `roxygenise()` alterar a API ou remover documentação, não prossiga
até resolver a inconsistência.

------------------------------------------------------------------------

# PARTE F. INSTALAÇÃO DA FONTE E TESTES

## 17. Instalar a fonte em biblioteca limpa

Na pasta que contém `agriSoilHealth/`:

### Linux/macOS

``` bash
R CMD INSTALL --preclean --clean -l "$R_LIBS_USER" agriSoilHealth
```

### Windows PowerShell

``` powershell
R CMD INSTALL --preclean --clean -l "$env:R_LIBS_USER" .\agriSoilHealth
```

Confirme:

``` bash
Rscript -e 'library(agriSoilHealth); print(packageVersion("agriSoilHealth")); print(.libPaths())'
```

Resultado esperado:

``` text
1.0.0
```

------------------------------------------------------------------------

## 18. Executar todos os testes testthat

Há duas rotas recomendadas.

### Rota A, diretamente na fonte

Na raiz `agriSoilHealth/`:

``` bash
Rscript -e 'testthat::test_local(".", reporter = "summary")'
```

### Rota B, como parte do R CMD check

A Rota B é obrigatória e ocorrerá posteriormente. A Rota A permite
diagnosticar falhas mais cedo.

Nenhum teste científico deve ser removido apenas para obter um check
verde. Se um teste dependente de backend opcional for pulado, verifique
se o backend está realmente instalado e corrija a configuração antes do
gate final.

Registre a saída:

``` bash
Rscript -e 'testthat::test_local(".", reporter = "summary")' 2>&1 | tee ../logs/02_testthat.log
```

PowerShell:

``` powershell
Rscript -e "testthat::test_local('.', reporter='summary')" 2>&1 | Tee-Object ..\logs\02_testthat.log
```

------------------------------------------------------------------------

## 19. Verificar especificamente o gate de compatibilidade da API

``` bash
Rscript -e 'testthat::test_file("tests/testthat/test-api-stability-100.R")'
```

Esse teste compara a API realmente exportada com o conjunto completo
congelado da 1.0.0.

Verifique também os testes históricos:

``` bash
Rscript -e 'testthat::test_file("tests/testthat/test-version-030.R"); testthat::test_file("tests/testthat/test-version-040.R"); testthat::test_file("tests/testthat/test-version-050.R"); testthat::test_file("tests/testthat/test-version-060.R"); testthat::test_file("tests/testthat/test-version-070.R"); testthat::test_file("tests/testthat/test-version-080.R"); testthat::test_file("tests/testthat/test-version-090.R"); testthat::test_file("tests/testthat/test-version-100.R")'
```

Apenas `test-version-100.R` deve exigir igualdade exata com 1.0.0. Os
testes anteriores verificam retenção da API histórica.

------------------------------------------------------------------------

## 20. Executar o teste de integração 1.0.0

``` bash
Rscript -e 'testthat::test_file("tests/testthat/test-integration-100.R")'
```

Esse teste conecta:

``` text
data
-> design
-> harmonisation
-> explicit scoring
-> soil functions
-> optional integrated index
-> diagnosis
-> tidy interoperability
```

Uma falha aqui é um bloqueador de release mesmo quando testes unitários
isolados passam.

------------------------------------------------------------------------

## 21. Executar o gate dos datasets congelados

``` bash
Rscript -e 'testthat::test_file("tests/testthat/test-dataset-freeze-100.R")'
```

Além disso, repita o SHA-256 do manifesto conforme a seção 10.

------------------------------------------------------------------------

# PARTE G. CONTROLES NUMÉRICOS

## 22. Executar o smoke test numérico contra a instalação da fonte

Com o pacote 1.0.0 instalado na biblioteca isolada:

``` bash
Rscript tools/numerical_smoke.R
```

Resultado esperado:

``` text
agriSoilHealth 1.0.0 numerical smoke tests: PASS
```

O script verifica numericamente:

- conversões de unidades;
- scoring linear more/less/range;
- índice integrado com solução analítica conhecida;
- diagnóstico com índice explícito e ausência de classificação universal
  padrão;
- fumigação-extração com solução analítica conhecida;
- Shannon e Pielou para abundâncias iguais;
- coeficientes de um modelo linear determinístico;
- mudança temporal pareada por aritmética exata;
- estrutura do dataset didático principal;
- geração de relatório Markdown.

As tolerâncias estão documentadas em `NUMERICAL_VALIDATION.md`.

------------------------------------------------------------------------

## 23. Controles numéricos independentes recomendados

Além do script automático, rode no R:

``` r

library(agriSoilHealth)

stopifnot(all.equal(
  soilhealth_convert(1.5, "%", "g kg-1", "mass_fraction"),
  15,
  tolerance = 1e-12
))

stopifnot(all.equal(
  soilhealth_score_more(c(0, 5, 10), 0, 10),
  c(0, 0.5, 1),
  tolerance = 1e-12
))

stopifnot(all.equal(
  soilhealth_score_less(c(0, 5, 10), 0, 10),
  c(1, 0.5, 0),
  tolerance = 1e-12
))
```

Nunca altere a tolerância apenas para fazer um teste falho passar.
Primeiro determine se a diferença é arredondamento esperado, mudança de
backend, alteração metodológica ou erro.

------------------------------------------------------------------------

# PARTE H. BACKENDS OPCIONAIS

## 24. Modelos mistos, medidas repetidas e emmeans

Confirme:

``` r

stopifnot(requireNamespace("nlme", quietly = TRUE))
stopifnot(requireNamespace("emmeans", quietly = TRUE))
```

Execute a suíte relacionada:

``` bash
Rscript -e 'testthat::test_file("tests/testthat/test-inference-optional.R")'
Rscript -e 'testthat::test_file("tests/testthat/test-monitoring-trend.R")'
```

Verifique especialmente:

- interceptos aleatórios explícitos;
- AR(1) e simetria composta quando solicitadas;
- unicidade unidade x tempo;
- ausência de pseudorrepetição por linhas longas;
- médias marginais derivadas do modelo, não médias brutas substitutas;
- contrastes planejados com ajuste explicitamente declarado.

------------------------------------------------------------------------

## 25. Stack espacial completo

Confirme versões e bibliotecas externas:

``` r

for (p in c("sf", "terra", "gstat", "spdep")) {
  cat(p, as.character(packageVersion(p)), "\n")
}

sf::sf_extSoftVersion()
terra::gdal(lib = "all")
```

Execute todos os testes espaciais:

``` bash
Rscript -e 'testthat::test_dir("tests/testthat", filter = "spatial", reporter = "summary")'
```

Inspecione que:

1.  CRS geográfico não seja usado silenciosamente como distância
    métrica;
2.  coordenadas duplicadas sejam rejeitadas;
3.  variogramas direcionais não sejam combinados implicitamente;
4.  krigagem por regressão exija covariáveis em `newdata`;
5.  predição, variância e erro-padrão sejam retornados juntos;
6.  LOOCV seja identificada como não espacialmente bloqueada;
7.  hotspots usem p-valores ajustados conforme solicitado;
8.  rasterização aceite apenas grade regular.

------------------------------------------------------------------------

## 26. Camada biológica e microbiológica

``` bash
Rscript -e 'testthat::test_dir("tests/testthat", filter = "biology", reporter = "summary")'
```

Verifique ainda os arquivos `test-biology-*` e confirme:

- `k` de fumigação-extração é sempre explícito;
- flush negativo não se torna biomassa positiva silenciosamente;
- enzimas incompatíveis por unidade ou método não são agregadas;
- PLFA exige mapa marcador-grupo do usuário;
- abundâncias duplicadas por amostra x táxon são rejeitadas;
- diversidade permanece descritiva;
- funções biológicas agregam scores já comparáveis, não medições brutas
  heterogêneas.

------------------------------------------------------------------------

# PARTE I. VINHETAS E DOCUMENTAÇÃO

## 27. Renderizar todas as 11 vinhetas

Liste:

``` r

v <- sort(list.files("vignettes", pattern = "[.]Rmd$", full.names = TRUE))
print(v)
stopifnot(length(v) == 11L)
```

Construa:

``` r

tools::buildVignettes(dir = ".")
```

Ou renderize individualmente para localizar erros:

``` r

for (f in v) {
  message("Rendering: ", f)
  rmarkdown::render(f, quiet = FALSE, envir = new.env(parent = globalenv()))
}
```

A renderização deve ocorrer em sessão limpa. Não aceite vinheta que
funcione apenas porque objetos de uma vinheta anterior permanecem no
ambiente.

A vinheta final obrigatória é:

``` text
v10-foundations-to-advanced-tutorial.Rmd
```

Ela deve conectar os fundamentos ao diagnóstico sem usar dados externos
locais.

------------------------------------------------------------------------

## 28. Verificar exemplos da documentação Rd

`R CMD check` executará os exemplos, mas uma inspeção antecipada é útil:

``` r

rd <- list.files("man", pattern = "[.]Rd$", full.names = TRUE)
invisible(lapply(rd, tools::parse_Rd))
```

Também é possível gerar um manual de teste quando LaTeX está disponível:

``` bash
R CMD Rd2pdf . --output=agriSoilHealth-manual.pdf
```

Falha de PDF por ausência do toolchain LaTeX deve ser resolvida no
ambiente de release, não ocultada com `--no-manual` no gate final.

------------------------------------------------------------------------

# PARTE J. RELATÓRIOS E EXPORTAÇÃO

## 29. Testar Markdown e HTML

``` r

library(agriSoilHealth)

s <- data.frame(
  sample_id = rep(c("A", "B"), each = 3),
  indicator = rep(c("soc", "aggregate_stability", "respiration"), 2),
  score = c(0.8, 0.7, 0.6, 0.4, 0.5, 0.3)
)

i <- soilhealth_index(s)
d <- soilhealth_diagnose(s, index = i)

soilhealth_report(d, "markdown", "report_100.md", overwrite = TRUE)
soilhealth_report(d, "html", "report_100.html", overwrite = TRUE)
soilhealth_dashboard(d, "dashboard_100.html", overwrite = TRUE)

stopifnot(file.exists("report_100.md"))
stopifnot(file.exists("report_100.html"))
stopifnot(file.exists("dashboard_100.html"))
```

Abra HTML e dashboard no navegador e inspecione visualmente:

- título;
- tabelas;
- identificadores;
- explicação não causal;
- proveniência;
- ausência de recursos externos quebrados.

------------------------------------------------------------------------

## 30. Testar DOCX e PDF

Com Pandoc disponível:

``` r

rmarkdown::pandoc_available()
```

DOCX:

``` r

soilhealth_report(d, "docx", "report_100.docx", overwrite = TRUE)
stopifnot(file.exists("report_100.docx"))
```

PDF, com LaTeX disponível:

``` r

soilhealth_report(d, "pdf", "report_100.pdf", overwrite = TRUE)
stopifnot(file.exists("report_100.pdf"))
```

Abra ambos e verifique visualmente caracteres especiais, tabelas,
títulos e paginação.

------------------------------------------------------------------------

## 31. Testar CSV bundle e RDS

``` r

soilhealth_export(d, "export_100", "csv_bundle", overwrite = TRUE)
soilhealth_export(d, "diagnosis_100.rds", "rds", overwrite = TRUE)

stopifnot(dir.exists("export_100"))
stopifnot(file.exists("diagnosis_100.rds"))

r <- readRDS("diagnosis_100.rds")
stopifnot(S7::S7_inherits(r, SoilHealthDiagnosis))
```

Confirme que o bundle CSV contém tabelas semanticamente separadas e
`EXPORT_MANIFEST.txt`.

------------------------------------------------------------------------

# PARTE K. BUILD FINAL

## 32. Limpar artefatos de validação da pasta fonte

Não deixe dentro da raiz do pacote:

``` text
*.Rcheck/
.Rhistory
.RData
report_100.*
dashboard_100.html
export_100/
diagnosis_100.rds
vignettes/*.html gerados manualmente
```

Use diretórios externos para logs e saídas.

Repita antes do build:

``` bash
python tools/validate_static.py
Rscript tools/preflight_release.R
```

------------------------------------------------------------------------

## 33. Congelar SOURCE_MANIFEST_SHA256.txt

O source manifest deve ser gerado somente após a última alteração de
código/documentação.

### Linux

Na raiz do pacote, excluindo o próprio manifesto:

``` bash
find . -type f ! -name SOURCE_MANIFEST_SHA256.txt -print0 \
  | sort -z \
  | xargs -0 sha256sum \
  | sed 's#  \./#  #' > SOURCE_MANIFEST_SHA256.txt
```

Revise:

``` bash
wc -l SOURCE_MANIFEST_SHA256.txt
head SOURCE_MANIFEST_SHA256.txt
```

Depois:

``` bash
Rscript tools/preflight_release.R
```

O preflight passa a conferir também o source manifest.

No Windows, recomenda-se usar Git Bash/WSL para produzir um manifesto no
mesmo formato. Alternativamente, gere uma tabela PowerShell separada
para auditoria e mantenha o manifesto fornecido na fonte sem alteração.

**Não edite nenhum arquivo da fonte depois de congelar o manifesto.** Se
editar, regenere o manifesto do zero.

------------------------------------------------------------------------

## 34. Construir com R CMD build

Saia da pasta fonte e execute a partir do diretório pai:

### Linux/macOS

``` bash
R CMD build agriSoilHealth
```

### Windows PowerShell

``` powershell
R CMD build .\agriSoilHealth
```

Resultado esperado:

``` text
agriSoilHealth_1.0.0.tar.gz
```

Esse arquivo é o candidato real à release R.

Não reconstrua o tarball manualmente com `tar`, `gzip`, 7-Zip ou Python
para substituir o resultado de `R CMD build`.

------------------------------------------------------------------------

## 35. Inspecionar o conteúdo do tarball construído

### Linux/macOS

``` bash
tar -tzf agriSoilHealth_1.0.0.tar.gz | head -80
```

### Windows

Use:

``` powershell
tar -tzf .\agriSoilHealth_1.0.0.tar.gz | Select-Object -First 80
```

Confirme que itens de desenvolvimento excluídos por `.Rbuildignore`,
como `tools/` e `data-raw/`, não aparecem no tarball de pacote.

Confirme a versão dentro do tarball após extração temporária:

``` bash
mkdir -p _tar_inspect
cd _tar_inspect
tar -xzf ../agriSoilHealth_1.0.0.tar.gz
Rscript -e 'd <- read.dcf("agriSoilHealth/DESCRIPTION"); stopifnot(d[1,"Version"] == "1.0.0")'
cd ..
```

------------------------------------------------------------------------

# PARTE L. R CMD CHECK SOBRE O ARTEFATO EXATO

## 36. Criar diretório de check limpo

``` bash
mkdir -p _check_ash100
cd _check_ash100
```

Copie ou referencie o tarball produzido por `R CMD build`.

------------------------------------------------------------------------

## 37. Executar R CMD check –as-cran

### Linux/macOS

``` bash
_R_CHECK_FORCE_SUGGESTS_=true \
R CMD check --as-cran ../agriSoilHealth_1.0.0.tar.gz
```

### Windows PowerShell

``` powershell
$env:_R_CHECK_FORCE_SUGGESTS_ = "true"
R CMD check --as-cran ..\agriSoilHealth_1.0.0.tar.gz
```

Não use `--no-vignettes`, `--no-manual`, `--no-tests` ou `--no-examples`
no gate final.

------------------------------------------------------------------------

## 38. Critério de aprovação do R CMD check

Meta da release:

``` text
Status: OK
0 errors | 0 warnings | 0 notes
```

Se houver NOTE, ela deve ser analisada individualmente. Algumas NOTEs
podem depender do ambiente, mas a release não deve ser declarada
validada enquanto uma NOTE permanecer sem explicação documentada.

Abra:

``` text
agriSoilHealth.Rcheck/00check.log
```

Linux:

``` bash
grep -E "ERROR|WARNING|NOTE|Status" agriSoilHealth.Rcheck/00check.log
```

PowerShell:

``` powershell
Select-String -Path .\agriSoilHealth.Rcheck\00check.log -Pattern "ERROR|WARNING|NOTE|Status"
```

Arquive `00check.log` junto ao registro da release.

------------------------------------------------------------------------

# PARTE M. REINSTALAR O TARBALL VALIDADO

## 39. Criar segunda biblioteca totalmente limpa

Linux:

``` bash
cd ..
mkdir -p _lib_ash100_tarball
export R_LIBS_USER="$(pwd)/_lib_ash100_tarball"
```

Windows PowerShell:

``` powershell
New-Item -ItemType Directory -Force .\_lib_ash100_tarball | Out-Null
$env:R_LIBS_USER = (Resolve-Path .\_lib_ash100_tarball).Path
```

Instale primeiro as dependências nesse ambiente, se necessário.

------------------------------------------------------------------------

## 40. Instalar exatamente o tarball aprovado

``` bash
R CMD INSTALL -l "$R_LIBS_USER" agriSoilHealth_1.0.0.tar.gz
```

Windows:

``` powershell
R CMD INSTALL -l "$env:R_LIBS_USER" .\agriSoilHealth_1.0.0.tar.gz
```

Confirme:

``` bash
Rscript -e 'library(agriSoilHealth); stopifnot(as.character(packageVersion("agriSoilHealth")) == "1.0.0"); print(packageVersion("agriSoilHealth")); print(find.package("agriSoilHealth"))'
```

------------------------------------------------------------------------

## 41. Reexecutar os controles numéricos contra o tarball instalado

O script `tools/numerical_smoke.R` está na fonte de desenvolvimento, não
no tarball de pacote. Execute-o apontando a sessão R para a biblioteca
onde o tarball foi instalado:

``` bash
Rscript agriSoilHealth/tools/numerical_smoke.R
```

Se estiver em outro diretório, use o caminho absoluto do script.

Resultado esperado:

``` text
agriSoilHealth 1.0.0 numerical smoke tests: PASS
```

Essa repetição é obrigatória porque valida o artefato instalado, e não
apenas a árvore de desenvolvimento.

------------------------------------------------------------------------

# PARTE N. CHECKSUM FINAL E ARQUIVAMENTO

## 42. Gerar SHA-256 do tarball produzido por R CMD build

### Linux

``` bash
sha256sum agriSoilHealth_1.0.0.tar.gz > agriSoilHealth_1.0.0_VALIDATED_SHA256.txt
cat agriSoilHealth_1.0.0_VALIDATED_SHA256.txt
```

### Windows PowerShell

``` powershell
Get-FileHash .\agriSoilHealth_1.0.0.tar.gz -Algorithm SHA256 |
  Format-List |
  Out-File .\agriSoilHealth_1.0.0_VALIDATED_SHA256.txt
```

Não volte a compactar, editar ou regenerar o tarball depois desse passo.

------------------------------------------------------------------------

## 43. Arquivos mínimos a arquivar para uma release científica

Guarde juntos:

``` text
agriSoilHealth_1.0.0.tar.gz
agriSoilHealth_1.0.0_VALIDATED_SHA256.txt
00check.log
sessionInfo.txt
installed_packages.txt
optional_backends.txt
```

Gere os metadados:

``` bash
Rscript -e 'capture.output(sessionInfo(), file="sessionInfo.txt")'
Rscript -e 'ip <- installed.packages()[,c("Package","Version","LibPath")]; write.csv(ip,"installed_packages.txt",row.names=FALSE)'
Rscript -e 'p <- c("S7","testthat","knitr","rmarkdown","nlme","emmeans","sf","terra","gstat","spdep"); z <- data.frame(package=p, version=vapply(p,function(x) if(requireNamespace(x,quietly=TRUE)) as.character(packageVersion(x)) else NA_character_, character(1))); write.csv(z,"optional_backends.txt",row.names=FALSE)'
```

Para análises publicadas, guarde também os objetos finais RDS, regras de
scoring, definição da referência, seeds, especificações de modelos e CRS
conforme `REPRODUCIBILITY.md`.

------------------------------------------------------------------------

# PARTE O. VALIDAÇÃO CRUZADA EM OUTRAS VERSÕES DE R

## 44. Compatibilidade mínima R 4.3.x

Em uma instalação independente do R 4.3.x:

1.  crie biblioteca limpa;
2.  instale todas as dependências disponíveis;
3.  instale o mesmo `agriSoilHealth_1.0.0.tar.gz` já validado;
4.  execute os testes e o smoke numérico;
5.  registre qualquer diferença de backend.

Não altere o tarball para fazê-lo funcionar na versão antiga. Se houver
incompatibilidade real apesar de `Depends: R (>= 4.3.0)`, corrija a
fonte e reinicie todo o processo de build/check/hash.

------------------------------------------------------------------------

## 45. R-devel

R-devel serve como sinal antecipado, não como substituto da release
corrente.

Execute no mesmo tarball:

``` bash
R CMD check --as-cran agriSoilHealth_1.0.0.tar.gz
```

Registre alterações de comportamento ou warnings introduzidos pelo
R-devel separadamente.

------------------------------------------------------------------------

# PARTE P. CRITÉRIOS CIENTÍFICOS DE NO-GO

## 46. Interromper a release se qualquer uma destas situações ocorrer

A release é **NO-GO** se houver:

- ERROR ou WARNING em `R CMD check`;
- NOTE sem explicação e revisão;
- falha no manifesto SHA-256;
- falha de parsing;
- remoção inesperada de exportação pública;
- alteração dos datasets congelados sem decisão explícita;
- teste unitário ou de integração falho;
- smoke numérico falho;
- diferença numérica acima da tolerância sem causa conhecida;
- vinheta que não renderiza em sessão limpa;
- relatório Markdown/HTML quebrado;
- índice global criado implicitamente;
- classificação universal introduzida como default;
- pseudorrepetição detectada em exemplos ou testes;
- reamostragem de linhas no lugar da unidade independente;
- mapa sem incerteza quando a função exige predição espacial;
- biomassa microbiana calculada sem coeficiente explicitamente
  declarado;
- PLFA usando dicionário de biomarcadores implícito;
- microbioma bruto sendo tratado como tabela processada;
- checksum do tarball arquivado diferente do tarball checado.

------------------------------------------------------------------------

# PARTE Q. MATRIZ FINAL DE RESULTADOS

## 47. Tabela a preencher durante a validação

| Gate | Windows R atual | Linux R atual | R 4.3.x | R-devel | Resultado final |
|----|----|----|----|----|----|
| Source SHA-256 |  |  |  |  |  |
| Dataset SHA-256 |  |  |  |  |  |
| Static Python validator |  |  |  |  |  |
| R preflight |  |  |  |  |  |
| Parse R/tests/vignettes |  |  |  |  |  |
| API stability |  |  |  |  |  |
| Full testthat |  |  |  |  |  |
| Numerical smoke |  |  |  |  |  |
| Mixed/repeated backend |  |  |  |  |  |
| Spatial backend |  |  |  |  |  |
| 11 vignettes |  |  |  |  |  |
| Markdown/HTML report |  |  |  |  |  |
| DOCX/PDF report |  |  |  |  |  |
| R CMD build |  |  |  |  |  |
| R CMD check –as-cran |  |  |  |  |  |
| Clean tarball install |  |  |  |  |  |
| Smoke after tarball install |  |  |  |  |  |
| Final tarball SHA-256 |  |  |  |  |  |

------------------------------------------------------------------------

# PARTE R. COMANDO RESUMIDO PARA O GATE PRINCIPAL

## 48. Linux, após dependências instaladas

Na pasta pai da fonte:

``` bash
export R_LIBS_USER="$(pwd)/_lib_ash100"
mkdir -p "$R_LIBS_USER" logs

cd agriSoilHealth
python3 tools/validate_static.py
Rscript tools/preflight_release.R
Rscript -e 'testthat::test_local(".", reporter="summary")'
Rscript tools/numerical_smoke.R
Rscript -e 'tools::buildVignettes(dir=".")'
cd ..

R CMD build agriSoilHealth
mkdir -p _check_ash100
cd _check_ash100
_R_CHECK_FORCE_SUGGESTS_=true R CMD check --as-cran ../agriSoilHealth_1.0.0.tar.gz
cd ..

mkdir -p _lib_ash100_tarball
export R_LIBS_USER="$(pwd)/_lib_ash100_tarball"
R CMD INSTALL -l "$R_LIBS_USER" agriSoilHealth_1.0.0.tar.gz
Rscript agriSoilHealth/tools/numerical_smoke.R
sha256sum agriSoilHealth_1.0.0.tar.gz > agriSoilHealth_1.0.0_VALIDATED_SHA256.txt
```

------------------------------------------------------------------------

## 49. Windows PowerShell, após dependências instaladas

Na pasta pai da fonte:

``` powershell
New-Item -ItemType Directory -Force .\_lib_ash100 | Out-Null
New-Item -ItemType Directory -Force .\logs | Out-Null
$env:R_LIBS_USER = (Resolve-Path .\_lib_ash100).Path

Set-Location .\agriSoilHealth
python .\tools\validate_static.py
Rscript .\tools\preflight_release.R
Rscript -e "testthat::test_local('.', reporter='summary')"
Rscript .\tools\numerical_smoke.R
Rscript -e "tools::buildVignettes(dir='.')"
Set-Location ..

R CMD build .\agriSoilHealth
New-Item -ItemType Directory -Force .\_check_ash100 | Out-Null
Set-Location .\_check_ash100
$env:_R_CHECK_FORCE_SUGGESTS_ = "true"
R CMD check --as-cran ..\agriSoilHealth_1.0.0.tar.gz
Set-Location ..

New-Item -ItemType Directory -Force .\_lib_ash100_tarball | Out-Null
$env:R_LIBS_USER = (Resolve-Path .\_lib_ash100_tarball).Path
R CMD INSTALL -l "$env:R_LIBS_USER" .\agriSoilHealth_1.0.0.tar.gz
Rscript .\agriSoilHealth\tools\numerical_smoke.R
Get-FileHash .\agriSoilHealth_1.0.0.tar.gz -Algorithm SHA256
```

------------------------------------------------------------------------

# 50. Critério final de liberação

A versão **agriSoilHealth 1.0.0** pode ser considerada localmente
validada somente quando:

1.  a fonte utilizada está identificada por hash;
2.  os sete datasets congelados conferem com o manifesto e são
    reproduzidos por `tools/verify_datasets.R`;
3.  preflight estático e R passam;
4.  toda a suíte testthat passa;
5.  o gate de API 1.0.0 passa;
6.  o teste de integração passa;
7.  o smoke numérico passa;
8.  as 11 vinhetas renderizam;
9.  backends opcionais relevantes passam;
10. relatórios e exportações são verificados;
11. `R CMD build` produz `agriSoilHealth_1.0.0.tar.gz`;
12. `R CMD check --as-cran` é executado sobre esse mesmo arquivo;
13. o mesmo tarball é instalado em biblioteca limpa;
14. o smoke numérico passa novamente contra essa instalação;
15. o SHA-256 final é registrado;
16. o tarball arquivado ou submetido possui exatamente o mesmo SHA-256
    do tarball validado.

Qualquer mudança na fonte após o build invalida a identidade do artefato
e exige repetição do ciclo a partir do preflight e da geração dos
manifestos.
