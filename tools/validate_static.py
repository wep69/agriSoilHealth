from pathlib import Path
import csv, re, sys, hashlib
from collections import Counter
root=Path(__file__).resolve().parents[1]
errors=[]; checks=[]

def ok(label, cond, detail=''):
    (checks.append if cond else errors.append)((label, detail))

def strip_r(text):
    out=[]; i=0; n=len(text); quote=None
    while i<n:
        c=text[i]
        if quote:
            if c=='\\': i+=2; continue
            if c==quote: quote=None
            i+=1; continue
        if c in ('"', "'"): quote=c; i+=1; continue
        if c=='#':
            while i<n and text[i]!='\n': i+=1
            continue
        out.append(c); i+=1
    return ''.join(out)

def suspicious_escapes(text):
    valid=set("abfnrtv\\'\"01234567xuU")
    out=[]; i=0; line=1; quote=None
    while i < len(text):
        c=text[i]
        if c == "\n": line += 1
        if quote is not None:
            if c == "\\":
                if i + 1 < len(text):
                    nxt=text[i+1]
                    if nxt != "\n" and nxt not in valid: out.append((line, "\\" + nxt))
                i += 2; continue
            if c == quote: quote=None
            i += 1; continue
        if c in ("\"", "'"): quote=c
        i += 1
    return out

desc=(root/'DESCRIPTION').read_text(encoding='utf-8')
ok('DESCRIPTION version 1.0.0','Version: 1.0.0' in desc)
ok('R >= 4.3.0','Depends: R (>= 4.3.0)' in desc)
ok('S7 dependency','S7 (>= 0.2.2)' in desc)
ok('graphics dependency declared','    graphics,' in desc)
ok('stats dependency declared','    stats,' in desc)
ok('nlme optional dependency','nlme (>= 3.1-170)' in desc)
ok('emmeans optional dependency','emmeans (>= 2.0.4)' in desc)
ok('sf optional dependency','sf (>= 1.1-2)' in desc)
ok('terra optional dependency','terra (>= 1.9-46)' in desc)
ok('gstat optional dependency','gstat (>= 2.1-6)' in desc)
ok('spdep optional dependency','spdep (>= 1.4-2)' in desc)
ok('no mandatory bootstrap dependency','boot' not in re.findall(r'(?ms)^Imports:\n(.*?)(?:\n[A-Z][A-Za-z/]+:|\Z)',desc)[0] if re.findall(r'(?ms)^Imports:\n(.*?)(?:\n[A-Z][A-Za-z/]+:|\Z)',desc) else True)
ok('maintainer email present','wep@cca.ufpb.br' in desc)

exports=[]
for line in (root/'NAMESPACE').read_text().splitlines():
    m=re.match(r'export\(([^)]+)\)',line.strip())
    if m: exports.append(m.group(1))
ok('exports are unique',len(exports)==len(set(exports)),str(len(exports)))
ok('stable 1.0.0 export count',len(exports)==122,str(len(exports)))

rfiles=list((root/'R').glob('*.R'))
rtext='\n'.join(p.read_text(encoding='utf-8') for p in rfiles)
defs=re.findall(r'(?m)^([.A-Za-z][A-Za-z0-9_.]*)\s*<-\s*(?:function\s*\(|S7::new_class\s*\()', rtext)
counts=Counter(defs)
ok('R functions/classes have unique definitions', all(v==1 for v in counts.values()), str([k for k,v in counts.items() if v>1]))
for name in exports:
    patt1=re.compile(r'(?m)^'+re.escape(name)+r'\s*<-\s*function\s*\(')
    patt2=re.compile(r'(?m)^'+re.escape(name)+r'\s*<-\s*S7::new_class\s*\(')
    ok('export defined: '+name, bool(patt1.search(rtext) or patt2.search(rtext)))

aliases=[]
for p in (root/'man').glob('*.Rd'):
    aliases += re.findall(r'\\alias\{([^}]+)\}',p.read_text(encoding='utf-8'))
for name in exports:
    ok('export documented: '+name, name in aliases)

# Each exported function must be exercised repeatedly across user documentation,
# vignettes, and tests. S7 class constructors are covered by their class and
# integration tests but are not required to look like function-call examples.
usage_sources=[]
for folder, pattern in [('man','*.Rd'),('vignettes','*.Rmd'),('tests/testthat','*.R')]:
    usage_sources.extend(p.read_text(encoding='utf-8') for p in (root/folder).glob(pattern))
usage_text='\n'.join(usage_sources)
for name in exports:
    if name.startswith('SoilHealth'):
        continue
    n_use=len(re.findall(r'(?<![A-Za-z0-9_.])'+re.escape(name)+r'\s*\(', usage_text))
    ok('export has at least three usage exemplars: '+name, n_use >= 3, str(n_use))

for p in root.rglob('*.R'):
    t=strip_r(p.read_text(encoding='utf-8'))
    rel=str(p.relative_to(root))
    for a,b in [('(',')'),('{','}'),('[',']')]:
        ok(f'balanced {a}{b}: {rel}', t.count(a)==t.count(b), f'{t.count(a)} vs {t.count(b)}')

escape_issues=[]
for p in root.rglob('*.R'):
    for line, token in suspicious_escapes(p.read_text(encoding='utf-8')):
        escape_issues.append(f'{p.relative_to(root)}:{line}:{token}')
ok('no suspicious R string escapes', not escape_issues, '; '.join(escape_issues))

calls=set(re.findall(r'(?<![A-Za-z0-9_.])([.]sh_[A-Za-z0-9_]+)\s*\(', rtext))
defset=set(x for x in defs if x.startswith('.sh_'))
unresolved=sorted(calls-defset)
ok('all internal .sh_ calls resolve', not unresolved, ', '.join(unresolved))

# Foundation teaching data
with (root/'inst/extdata/soilhealth_demo.csv').open(encoding='utf-8',newline='') as f:
    rows=list(csv.DictReader(f))
ok('foundation demo has 144 rows',len(rows)==144,str(len(rows)))
ok('foundation demo has 24 sample IDs',len({r['sample_id'] for r in rows})==24)
ok('foundation demo has 6 indicators',len({r['indicator'] for r in rows})==6)
ok('foundation demo explicitly simulated',all(r['site']=='SIM_SITE_A' for r in rows))

# Longitudinal teaching data
with (root/'inst/extdata/soilhealth_longitudinal_demo.csv').open(encoding='utf-8',newline='') as f:
    long=list(csv.DictReader(f))
ok('longitudinal demo has 432 rows',len(long)==432,str(len(long)))
ok('longitudinal demo has 72 sample occasions',len({r['sample_id'] for r in long})==72)
ok('longitudinal demo has 18 persistent plots',len({r['plot'] for r in long})==18)
ok('longitudinal demo has 6 blocks',len({r['block'] for r in long})==6)
ok('longitudinal demo has 3 treatments',len({r['treatment'] for r in long})==3)
ok('longitudinal demo has 4 times',len({r['time'] for r in long})==4)
ok('longitudinal demo has 6 indicators',len({r['indicator'] for r in long})==6)
ok('longitudinal demo explicitly simulated',all(r['site']=='SIM_LONG_A' for r in long))
ok('longitudinal demo has one row per sample-indicator',len({(r['sample_id'],r['indicator']) for r in long})==len(long))

# Spatial teaching data
with (root/'inst/extdata/soilhealth_spatial_demo.csv').open(encoding='utf-8',newline='') as f:
    sp=list(csv.DictReader(f))
ok('spatial demo has 100 rows',len(sp)==100,str(len(sp)))
ok('spatial demo has 100 unique locations',len({(r['x_m'],r['y_m']) for r in sp})==100)
ok('spatial demo has 100 sample IDs',len({r['sample_id'] for r in sp})==100)
ok('spatial demo explicitly simulated',all(r['site']=='SIM_SPATIAL_A' and r['simulated']=='TRUE' for r in sp))
ok('spatial demo declares EPSG 31985',all(r['crs_epsg']=='31985' for r in sp))

# Biological teaching data
with (root/'inst/extdata/soilhealth_biology_demo.csv').open(encoding='utf-8',newline='') as f:
    bio=list(csv.DictReader(f))
ok('biology demo has 12 samples',len(bio)==12 and len({r['sample_id'] for r in bio})==12,str(len(bio)))
ok('biology demo explicitly simulated',all(r['site']=='SIM_BIO_A' and r['simulated']=='TRUE' for r in bio))
ok('biology demo has three treatments',len({r['treatment'] for r in bio})==3)
ok('biology demo has positive incubation support',all(float(r['soil_mass_g'])>0 and float(r['duration_h'])>0 for r in bio))
with (root/'inst/extdata/soilhealth_plfa_demo.csv').open(encoding='utf-8',newline='') as f:
    plfa=list(csv.DictReader(f))
ok('PLFA demo has 96 marker rows',len(plfa)==96,str(len(plfa)))
ok('PLFA demo has one sample-marker row',len({(r['sample_id'],r['marker']) for r in plfa})==len(plfa))
ok('PLFA demo explicitly simulated',all(r['simulated']=='TRUE' for r in plfa))
with (root/'inst/extdata/soilhealth_plfa_marker_map.csv').open(encoding='utf-8',newline='') as f:
    plfa_map=list(csv.DictReader(f))
ok('PLFA teaching map has eight unique markers',len(plfa_map)==8 and len({r['marker'] for r in plfa_map})==8)
with (root/'inst/extdata/soilhealth_microbiome_demo.csv').open(encoding='utf-8',newline='') as f:
    micro=list(csv.DictReader(f))
ok('microbiome demo has 240 processed rows',len(micro)==240,str(len(micro)))
ok('microbiome demo has one sample-feature row',len({(r['sample_id'],r['taxon']) for r in micro})==len(micro))
ok('microbiome demo explicitly processed and simulated',all(r['processed_table']=='TRUE' and r['simulated']=='TRUE' for r in micro))

# Package surface
required_050=[
 'SoilHealthUncertainty','soilhealth_bootstrap','soilhealth_uncertainty','soilhealth_propagate',
 'soilhealth_sensitivity','soilhealth_weight_sensitivity','soilhealth_reference_sensitivity',
 'soilhealth_scoring_sensitivity','soilhealth_rank_stability','soilhealth_superiority'
]
for name in required_050:
    ok('0.5.0 uncertainty API retained '+name,name in exports)
required_060=[
 'SoilHealthMonitoring','soilhealth_baseline','soilhealth_change','soilhealth_trajectory',
 'soilhealth_trend','soilhealth_mdc','soilhealth_change_classify','soilhealth_monitor'
]
for name in required_060:
    ok('0.6.0 API includes '+name,name in exports)
required_070=[
 'SoilHealthSpatial','soilhealth_spatial','soilhealth_spatial_autocorrelation',
 'soilhealth_variogram','soilhealth_spatial_model','soilhealth_spatial_grid',
 'soilhealth_krige','soilhealth_spatial_cv','soilhealth_hotspots','soilhealth_map'
]
for name in required_070:
    ok('0.7.0 API includes '+name,name in exports)
required_080=[
 'SoilHealthBiology','soilhealth_biology','soilhealth_respiration','soilhealth_microbial_biomass',
 'soilhealth_enzymes','soilhealth_plfa','soilhealth_diversity','soilhealth_microbiome','soilhealth_biofunction'
]
for name in required_080:
    ok('0.8.0 API includes '+name,name in exports)
required_090=[
 'SoilHealthDiagnosis','SoilHealthReport','soilhealth_diagnose','soilhealth_drivers',
 'soilhealth_limiting','soilhealth_explain','soilhealth_provenance','soilhealth_as_tidy',
 'soilhealth_table','soilhealth_plot','soilhealth_report','soilhealth_dashboard','soilhealth_export'
]
for name in required_090:
    ok('0.9.0 API includes '+name,name in exports)

ok('stable 1.0.0 R source files',len(rfiles)==24,str(len(rfiles)))
tests=list((root/'tests/testthat').glob('test-*.R'))
ok('stable 1.0.0 test files',len(tests)==72,str(len(tests)))
vigs=list((root/'vignettes').glob('*.Rmd'))
ok('eleven progressive vignettes',len(vigs)==11,str(len(vigs)))
ok('temporal monitoring vignette retained',(root/'vignettes/v06-temporal-monitoring.Rmd').exists())
ok('spatial vignette present',(root/'vignettes/v07-spatial-soil-health.Rmd').exists())
ok('biological vignette present',(root/'vignettes/v08-biological-microbiological-soil-health.Rmd').exists())
ok('diagnosis reporting vignette present',(root/'vignettes/v09-integrated-diagnosis-reporting.Rmd').exists())
ok('complete 1.0.0 tutorial present',(root/'vignettes/v10-foundations-to-advanced-tutorial.Rmd').exists())

classes=(root/'R/classes.R').read_text(encoding='utf-8')
ok('uncertainty class retained','SoilHealthUncertainty <- S7::new_class' in classes and 'draws = S7::class_data.frame' in classes)
ok('monitoring class stores observations and estimates','SoilHealthMonitoring <- S7::new_class' in classes and 'observations = S7::class_data.frame' in classes and 'estimates = S7::class_data.frame' in classes)
ok('monitoring class stores baseline and changes','baseline = S7::class_data.frame' in classes and 'changes = S7::class_data.frame' in classes)
ok('monitoring class can retain fitted trend model','fit = S7::class_any' in classes)
ok('spatial class stores sf data and products','SoilHealthSpatial <- S7::new_class' in classes and 'predictions = S7::class_any' in classes and 'variogram = S7::class_any' in classes and 'model = S7::class_any' in classes)
ok('spatial class stores CRS provenance','crs = S7::class_character' in classes and 'coordinates = S7::class_character' in classes)
ok('biology class stores raw data estimates and components','SoilHealthBiology <- S7::new_class' in classes and 'components = S7::class_list' in classes and 'estimates = S7::class_data.frame' in classes)
ok('diagnosis class retains profile drivers limitations and uncertainty','SoilHealthDiagnosis <- S7::new_class' in classes and 'components = S7::class_data.frame' in classes and 'drivers = S7::class_data.frame' in classes and 'limitations = S7::class_data.frame' in classes and 'uncertainty = S7::class_data.frame' in classes)
ok('report class records files and format','SoilHealthReport <- S7::new_class' in classes and 'files = S7::class_data.frame' in classes and 'format = S7::class_character' in classes)

utils=(root/'R/utils.R').read_text(encoding='utf-8')
ok('internal package version 1.0.0','.sh_package_version <- "1.0.0"' in utils)
ok('diagnosis class detector present','.sh_is_diagnosis' in utils)
ok('report class detector present','.sh_is_report' in utils)
ok('monitoring class detector present','.sh_is_monitoring' in utils)
ok('spatial class detector present','.sh_is_spatial' in utils)
ok('biology class detector present','.sh_is_biology' in utils)

unc=(root/'R/uncertainty.R').read_text(encoding='utf-8')
ok('RNG state is preserved','had_seed <- exists(".Random.seed"' in unc and 'assign(".Random.seed", old_seed' in unc)
ok('cluster bootstrap clones complete units','.sh_resample_units' in unc and '.bootstrap_original_unit' in unc)
ok('bootstrap unit must be explicit','must be declared explicitly as the independent resampling unit' in unc)
ok('pipeline propagation reruns callback','pipeline(bd, ...)' in unc)
ok('pipeline failures retained','failure_messages = unique(fail)' in unc)
ok('weight sensitivity distinguishes scenario interval','sensitivity_quantile_not_confidence' in unc)
ok('reference sensitivity is scenario based','method = "reference_scenarios"' in unc and 'stochastic = FALSE' in unc)
ok('ranking returns probability best','probability_best' in unc)
ok('superiority returns probability better','probability_a_better' in unc)

mon=(root/'R/monitoring.R').read_text(encoding='utf-8')
ok('monitoring time order is explicit','.sh_monitor_time_numeric' in mon)
ok('unordered ambiguous times are rejected','Monitoring time must be numeric, Date, POSIXt, numeric-like text, or an ordered factor' in mon)
ok('unit-time duplicates are rejected','monitoring-unit by time combination' in mon)
ok('static monitoring groups are checked','changes within at least one monitoring unit' in mon)
ok('baseline supports explicit common time','baseline_time = NULL' in mon and 'baseline_mode = if (is.null(baseline_time)) "unit_first" else "common_time"' in mon)
ok('relative zero baseline is explicit','baseline_zero_relative_undefined' in mon)
ok('trajectory slope is labelled descriptive','slope_interpretation = "descriptive_unit_level"' in mon)
ok('trend rejects repeated units under lm','Repeated monitoring units cannot be analysed with `method = \\"lm\\"`' in mon)
ok('trend supports AR1 residual correlation','nlme::corAR1' in mon)
ok('trend supports treatment-time interaction','"* .sh_monitor_time"' in mon)
ok('MDC uses paired power calculation','stats::power.t.test' in mon and 'type = "paired"' in mon)
ok('MDC is explicitly group mean change','minimum_detectable_mean_change_paired_design' in mon and 'group_mean_change_not_individual_measurement_error' in mon)
ok('MDC classification distinguishes scientific direction','higher_better' in mon and 'lower_better' in mon and 'neutral' in mon)
ok('monitor summary does not claim causal inference','Descriptive time intervals do not replace a design-aware treatment-by-time model' in mon)

spat=(root/'R/spatial.R').read_text(encoding='utf-8')
ok('spatial layer requires explicit CRS','`crs` must be declared explicitly' in spat)
ok('spatial layer rejects duplicate coordinates','one response observation per coordinate pair' in spat)
ok('distance methods require projected CRS','requires a projected CRS with meaningful linear distance units' in spat)
ok('spatial layer uses optional namespaces','.sh_require_namespace("sf"' in spat and '.sh_require_namespace("gstat"' in spat and '.sh_require_namespace("spdep"' in spat and '.sh_require_namespace("terra"' in spat)
ok('variogram is explicit','gstat::variogram' in spat)
ok('variogram model fitting is explicit','gstat::fit.variogram' in spat)
ok('directional variograms are explicit','alpha = NULL, tol_hor = NULL' in spat and 'tol.hor' in spat)
ok('multidirection model guardrail is explicit','multi-direction empirical variogram is a directional diagnostic' in spat)
ok('kriging returns uncertainty','prediction_variance' in spat and 'prediction_se' in spat)
ok('regression kriging requires prediction covariates','lacks kriging predictor column(s)' in spat)
ok('kriging guards negative variance','materially negative prediction variance' in spat)
ok('cross validation labels LOOCV','leave_one_out_not_spatially_blocked' in spat)
ok('cross validation reports standardized diagnostics','prediction_r2' in spat and 'rms_zscore' in spat and 'coverage_95' in spat)
ok('local Moran multiplicity adjustment','stats::p.adjust' in spat and 'local_moran_p_adjusted' in spat)
ok('maps require uncertainty','map_uncertainty_required = TRUE' in spat and 'standard_error' in spat)
ok('maps require regular grid','Raster conversion requires predictions on a regular x-y grid' in spat)
ok('spatial interpolation not causal','local_association_diagnostic_not_causal' in spat)

bio_src=(root/'R/biology.R').read_text(encoding='utf-8')
ok('respiration preserves carbon basis','co2_basis = c("CO2-C", "CO2")' in bio_src and '12 / 44' in bio_src)
ok('respiration requires positive support','Dry soil mass must be positive and finite' in bio_src and 'Incubation duration must be positive and finite' in bio_src)
ok('respiration requires finite cumulative CO2','Cumulative CO2 must be non-negative and finite' in bio_src)
ok('biological group summaries use column-wise interaction','do.call(interaction, c(d[by], list(drop = TRUE, lex.order = TRUE)))' in bio_src)
ok('microbial biomass coefficient is explicit','`k` must be one explicitly supplied extraction coefficient' in bio_src)
ok('microbial biomass default unit preserves element identity','paste0("mg ", element, " kg-1")' in bio_src)
ok('negative fumigation flush is explicit','Negative fumigation flush detected' in bio_src and 'negative_flush_set_na' in bio_src)
ok('enzyme cross-unit aggregation is guarded','Cannot aggregate enzyme activities within a process when units differ' in bio_src)
ok('enzyme aggregation requires method provenance','Declare `method_col` or scalar `method` before aggregating enzyme activities by process' in bio_src)
ok('enzyme automatic stoichiometry is excluded','no_automatic_stoichiometric_inference = TRUE' in bio_src)
ok('PLFA map is user supplied','marker_map_source = "user_supplied"' in bio_src and 'no_builtin_biomarker_assignments = TRUE' in bio_src)
ok('PLFA ambiguous marker double counting is rejected','Each PLFA marker must have one explicit group assignment' in bio_src)
ok('PLFA diversity is not manufactured','diversity_from_plfa_not_computed = TRUE' in bio_src)
ok('diversity is observed and descriptive','rarefaction_performed = FALSE' in bio_src and 'unobserved_taxa_corrected = FALSE' in bio_src)
ok('microbiome input is processed only','raw_sequence_processing = FALSE' in bio_src and 'differential_abundance = FALSE' in bio_src and 'compositional_inference = FALSE' in bio_src)
ok('microbiome supports descriptive dissimilarity','bray_curtis' in bio_src and 'jaccard' in bio_src)
ok('biofunction requires bounded scores','Biological function aggregation requires scores in [0, 1]' in bio_src)
ok('biofunction does not aggregate raw values','raw_measurements_not_aggregated = TRUE' in bio_src)

diag_src=(root/'R/diagnosis.R').read_text(encoding='utf-8')
ok('diagnosis rejects duplicated identifier component scores','one score per identifier-component combination' in diag_src)
ok('diagnosis never manufactures overall index','profile_only_no_integrated_index' in diag_src and 'overall_index_required_for_overall_condition = TRUE' in diag_src)
ok('diagnosis has no universal categorical thresholds','none_no_universal_classification' in diag_src and 'thresholds = NULL, labels = NULL' in diag_src)
ok('diagnosis requires complete explicit index alignment','supplied integrated index is missing diagnosis identifier' in diag_src)
ok('diagnosis requires explicit uncertainty alignment','Supplied uncertainty does not contain the diagnosis identifier column' in diag_src)
ok('diagnostic attribution is explicitly non causal','diagnostic_attribution_not_causal' in diag_src)
ok('diagnosis preserves component profile','components = comp' in diag_src)
ok('limiting pressure is explicit','limiting_pressure' in diag_src and '(1 - a$score)' in diag_src)
ok('diagnostic missingness preserves nominal weight mass','nominal_weight' in diag_src and 'available_weight_mass' in diag_src)
ok('empty component profiles are rejected','Every diagnosis identifier must have at least one finite component score' in diag_src)
ok('explicit index completeness is retained','index_completeness' in diag_src and 'index_n_features' in diag_src)
ok('explanation repeats non causal limitation','not causal effects' in diag_src)

report_src=(root/'R/reporting.R').read_text(encoding='utf-8')
ok('provenance extraction is explicit','soilhealth_provenance <- function' in report_src)
ok('tidy interoperability is explicit','soilhealth_as_tidy <- function' in report_src)
ok('HTML report is self contained','self_contained_html = format == "html"' in report_src)
ok('DOCX PDF reporting remains optional','rmarkdown::render' in report_src and '.sh_require_namespace("rmarkdown"' in report_src)
ok('dashboard is explicitly static','interactive = FALSE' in report_src and 'Static audit snapshot' in report_src)
ok('CSV export preserves semantic tables','diagnosis.csv' not in report_src and 'EXPORT_MANIFEST.txt' in report_src and '.sh_export_tables' in report_src)
ok('RDS export preserves typed object','saveRDS(x, path)' in report_src)
ok('CSV overwrite removes stale files','unlink(existing, recursive = TRUE, force = TRUE)' in report_src)

# Regression guardrails from 0.4.0
inf=(root/'R/inference.R').read_text(encoding='utf-8')
ok('simple model still rejects repeated units','Repeated observations of the analysis unit are present' in inf)
ok('unit-time duplicates still rejected','analysis-unit by time combination' in inf)
ok('mixed backend remains optional','requireNamespace(package, quietly = TRUE)' in inf and 'nlme::lme' in inf)
ok('AR1 correlation retained','nlme::corAR1' in inf)
ok('split plot nesting retained','paste("~ 1 |", .sh_bt(block), "/", .sh_bt(whole_plot))' in inf)
ok('diagnostics still avoid Shapiro gate','shapiro.test' not in inf)
ok('MANOVA still uses Pillai default','summary(fit, test = "Pillai")' in inf)

# Earlier scientific layers remain available
for name in ['soilhealth_reference','soilhealth_score','soilhealth_mds','soilhealth_functions','soilhealth_index',
             'soilhealth_model','soilhealth_repeated','soilhealth_splitplot']:
    ok('previous layer retained: '+name,name in exports)

plan=(root/'R/plan.R').read_text(encoding='utf-8')
ok('analysis plan exposes stable 1.0 stage','1.0.0-stable-consolidated-workflow' in plan)
ok('analysis plan recommends complete propagation','Use soilhealth_propagate()' in plan)
ok('analysis plan distinguishes deterministic scenarios','Keep reference/scoring-rule scenarios and weight-perturbation sensitivity distinct' in plan)
ok('analysis plan recommends ranking stability','Report rank stability or probability of superiority' in plan)
ok('analysis plan recommends explicit monitoring units','declare persistent monitoring units and time explicitly' in plan)
ok('analysis plan limits MDC interpretation','minimum detectable mean change only for paired group-level monitoring questions' in plan)
ok('analysis plan requires projected spatial support','projected CRS before distance-based spatial diagnostics' in plan)
ok('analysis plan requires map uncertainty','report prediction variance or standard error together with estimate maps' in plan)
ok('analysis plan separates kriging from replication','a kriged surface does not create experimental replication' in plan)
ok('analysis plan requires explicit biological coefficients','soilhealth_microbial_biomass()' in plan and 'conversion coefficients are explicitly documented' in plan)
ok('analysis plan rejects universal PLFA specificity','explicit marker-to-group map' in plan)
overview=(root/'vignettes/v00-overview.Rmd').read_text(encoding='utf-8')
ok('overview reflects stable 1.0 current stage','Version 1.0.0 consolidates the workflow' in overview)
ok('overview explains explicit-index diagnosis','overall condition is never manufactured during diagnosis' in overview)
ok('overview no longer defers spatial or biological layer','spatial modelling, advanced biological integration' not in overview)
ok('analysis plan keeps microbiome bioinformatics external','raw amplicon/metagenomic bioinformatics outside agriSoilHealth' in plan)
ok('analysis plan requires explicit index for overall diagnosis','supply an explicit SoilHealthIndex if an overall condition is required' in plan)
ok('analysis plan keeps drivers non causal','diagnostic attribution and limiting pressure, never as causal effect decomposition' in plan)
ok('analysis plan recommends provenance export','soilhealth_provenance() and soilhealth_export()' in plan)
ok('analysis plan recommends auditable reporting object','Generate soilhealth_report() or soilhealth_dashboard() only from an auditable SoilHealthDiagnosis object' in plan)

# Test content is scientifically targeted
txt='\n'.join(p.read_text(encoding='utf-8') for p in tests)
ok('RNG regression test present','preserves RNG' in txt or 'preserve' in txt and '.Random.seed' in txt)
ok('pipeline propagation test present','pipeline propagation' in txt)
ok('weight normalization test present','weights normalized' in txt or 'sampled weights normalized' in txt)
ok('reference sensitivity test present','reference sensitivity' in txt)
ok('scoring sensitivity test present','scoring-rule sensitivity' in txt)
ok('rank stability test present','rank stability' in txt)
ok('block bootstrap test present','block bootstrap preserves paired treatment structure' in txt)
ok('superiority probability test present','probability_a_better' in txt)

ok('monitoring baseline test present','baseline and paired change preserve monitoring units' in txt)
ok('trajectory test present','trajectory returns descriptive unit slopes' in txt)
ok('monitor summary test present','monitor produces time summaries and paired changes' in txt)
ok('MDC test present','minimum detectable change is a paired group-level quantity' in txt)
ok('trend test present','independent cross-sectional trend uses lm' in txt)
ok('duplicate unit-time guardrail test present','duplicate unit-time observations are rejected' in txt)
ok('unordered time guardrail test present','unordered nonnumeric monitoring labels are rejected' in txt)

ok('spatial CRS guardrail test present','distance methods reject unprojected geographic coordinates' in txt)
ok('spatial duplicate-support test present','unique coordinate pairs' in txt or 'one response observation per coordinate pair' in txt)
ok('spatial Moran test present','global spatial autocorrelation returns Moran diagnostics' in txt)
ok('spatial variogram test present','empirical variogram and fitted model retain provenance' in txt)
ok('directional variogram guardrail test present','directional variograms remain diagnostics until one direction is declared' in txt)
ok('regression kriging covariate test present','regression kriging requires prediction covariates on newdata' in txt)
ok('spatial kriging uncertainty test present','kriging returns prediction and uncertainty' in txt)
ok('spatial validation test present','LOOCV from supplied folds' in txt)
ok('spatial hotspot test present','adjust p values and classify clusters' in txt)
ok('spatial map test present','estimate with uncertainty rasters' in txt)
ok('legacy version tests no longer pin obsolete versions','expect_equal(as.character(utils::packageVersion("agriSoilHealth")), "0.6.0")' not in txt and 'expect_equal(as.character(utils::packageVersion("agriSoilHealth")), "0.5.0")' not in txt and 'expect_equal(as.character(utils::packageVersion("agriSoilHealth")), "0.4.0")' not in txt)
ok('biology duplicate guardrail test present','biological duplicates require an explicit replicate key' in txt)
ok('respiration numeric test present','respiration conversion respects carbon basis mass and time' in txt)
ok('fumigation coefficient test present','fumigation extraction requires explicit coefficient' in txt)
ok('fumigation default unit test present','expect_equal(z@unit, "mg C kg-1")' in txt)
ok('enzyme compatibility test present','enzyme process aggregation requires compatible units' in txt)
ok('enzyme method-provenance test present','enzyme aggregation requires analytical method provenance' in txt)
ok('PLFA explicit mapping test present','PLFA uses only explicit user marker assignments' in txt)
ok('diversity numeric test present','alpha diversity is descriptive and numerically correct' in txt)
ok('microbiome processed-table test present','microbiome integration retains processed matrix and descriptive distances' in txt)
ok('biofunction score-only test present','biological functions aggregate only pre-scored indicators' in txt)
ok('legacy 0.7 version test no longer pins obsolete version','expect_equal(as.character(utils::packageVersion("agriSoilHealth")), "0.7.0")' not in txt)

ok('legacy 0.8 version test no longer pins obsolete version','expect_equal(as.character(utils::packageVersion("agriSoilHealth")), "0.8.0")' not in txt)
ok('profile-only diagnosis test present','profile-only without explicit index' in txt)
ok('explicit-index diagnosis test present','uses only an explicitly supplied integrated index' in txt)
ok('non-causal driver decomposition test present','without causal claims' in txt)
ok('limiting component ranking test present','ranked by weighted deficit' in txt)
ok('diagnosis duplicate guardrail test present','duplicated identifier-component scores' in txt)
ok('explanation non-causal test present','diagnostic explanations remain non-causal' in txt)
ok('tidy interoperability test present','interoperability extraction preserves diagnosis layers' in txt)
ok('report file generation test present','markdown and HTML reports are generated without external reporting frameworks' in txt)
ok('static dashboard test present','static self-contained audit snapshot' in txt)
ok('CSV export test present','CSV export preserves separate semantic tables' in txt)
ok('RDS export test present','RDS export preserves the complete typed object' in txt)
ok('diagnostic plot test present','diagnostic plotting returns the displayed data invisibly' in txt)
ok('diagnosis alignment guardrail test present','index and uncertainty alignment cannot be ignored silently' in txt)
ok('no universal threshold test present','diagnosis has no universal categorical thresholds' in txt)
ok('CSV stale overwrite test present','CSV overwrite removes stale bundle files' in txt)
ok('diagnostic missingness test present','exposes available weight mass and rejects empty profiles' in txt)

# Stable 1.0.0 consolidation assets
for rel in [
    'VERSION_1.0.0_IMPLEMENTATION.md','RELEASE_CHECKLIST.md','NUMERICAL_VALIDATION.md',
    'API_STABILITY.md','REPRODUCIBILITY.md','tools/preflight_release.R','tools/numerical_smoke.R',
    'tools/verify_datasets.R','inst/extdata/DATASET_MANIFEST_SHA256.txt'
]:
    ok('1.0.0 asset present: '+rel,(root/rel).exists())

# Frozen dataset SHA-256 manifest
manifest=root/'inst/extdata/DATASET_MANIFEST_SHA256.txt'
expected_data={
    'soilhealth_demo.csv','soilhealth_longitudinal_demo.csv','soilhealth_spatial_demo.csv',
    'soilhealth_biology_demo.csv','soilhealth_plfa_demo.csv','soilhealth_plfa_marker_map.csv',
    'soilhealth_microbiome_demo.csv'
}
manifest_rows=[]
if manifest.exists():
    for line in manifest.read_text(encoding='utf-8').splitlines():
        m=re.match(r'^([0-9a-fA-F]{64})\s+\*?(.+)$',line.strip())
        if m: manifest_rows.append((m.group(1).lower(),m.group(2)))
ok('dataset manifest has seven well-formed rows',len(manifest_rows)==7,str(len(manifest_rows)))
ok('dataset manifest names are exact',{x[1] for x in manifest_rows}==expected_data,str({x[1] for x in manifest_rows}))
for digest,name in manifest_rows:
    fp=root/'inst/extdata'/name
    ok('dataset manifest file exists: '+name,fp.exists())
    if fp.exists():
        actual=hashlib.sha256(fp.read_bytes()).hexdigest()
        ok('dataset SHA-256: '+name,actual==digest,f'{actual} != {digest}')

ok('1.0 exact version test present','expect_equal(as.character(utils::packageVersion("agriSoilHealth")), "1.0.0")' in txt)
ok('legacy 0.9 test no longer pins obsolete version','expect_equal(as.character(utils::packageVersion("agriSoilHealth")), "0.9.0")' not in txt)
ok('1.0 API freeze test present','1.0.0 public API is frozen and complete' in txt and 'getNamespaceExports("agriSoilHealth")' in txt)
ok('1.0 integration test present','1.0.0 core workflow integrates data through diagnosis' in txt)
ok('1.0 dataset freeze test present','1.0.0 frozen teaching datasets keep their documented structure' in txt)
ok('1.0 numerical smoke script checks installed version','AGRISOILHEALTH_EXPECT_VERSION' in (root/'tools/numerical_smoke.R').read_text(encoding='utf-8'))
ok('1.0 preflight parses R sources','parse R/' in (root/'tools/preflight_release.R').read_text(encoding='utf-8'))
ok('1.0 dataset regeneration gate present','DATASET REGENERATION VERIFIED' in (root/'tools/verify_datasets.R').read_text(encoding='utf-8') and 'sys.source' in (root/'tools/verify_datasets.R').read_text(encoding='utf-8') and 'tolerance <- 1e-6' in (root/'tools/verify_datasets.R').read_text(encoding='utf-8'))
ok('1.0 complete tutorial states synthetic data boundary','not experimental evidence' in (root/'vignettes/v10-foundations-to-advanced-tutorial.Rmd').read_text(encoding='utf-8'))
ok('1.0 complete tutorial retains optional index rule','optional integrated number' in (root/'vignettes/v10-foundations-to-advanced-tutorial.Rmd').read_text(encoding='utf-8'))

bad=[]
for p in root.rglob('*'):
    if p.is_file() and p.suffix.lower() in {'.r','.rd','.md','.rmd'}:
        s=p.read_text(encoding='utf-8')
        for token in ['TODO','FIXME','PLACEHOLDER','—']:
            if token in s: bad.append(f'{p.relative_to(root)}:{token}')
ok('no provisional markers or em dash',not bad,'; '.join(bad))

if errors:
    print('STATIC VALIDATION FAILED')
    for x in errors: print('ERROR:',x)
    print('passed checks:',len(checks),'errors:',len(errors))
    sys.exit(1)
print('STATIC VALIDATION PASSED')
print('checks:',len(checks),'exports:',len(exports),'R files:',len(rfiles),'tests:',len(tests),'vignettes:',len(vigs))
