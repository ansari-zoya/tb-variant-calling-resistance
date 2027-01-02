# M. tuberculosis variant calling and drug-resistance profiling

Whole-genome sequencing analysis of three *Mycobacterium tuberculosis* isolates: sample **004-2**, analysed step by step, and two further isolates, **ERR2704678** and **ERR5987300**, run through the same steps with a Snakemake workflow. The steps are quality control, read trimming, variant calling, lineage assignment and genotypic drug-resistance profiling. For 004-2, two versions of TB-Profiler are compared.

> **Learning project.** This uses public data: sample 004-2 comes from the Galaxy training data (Zenodo record [3960260](https://zenodo.org/record/3960260)); the two extra isolates come from a training dataset of MTBC strains (Zenodo record [5911437](https://zenodo.org/record/5911437)). It is **not a clinical report** and must not be used for treatment decisions.

## Workflow overview

```mermaid
flowchart TD
    A["Paired-end reads (FASTQ)"] --> B["FastQC: raw read QC"]
    A --> C["fastp: adapter and quality trimming"]
    C --> D["Snippy: align to ancestral reference, call variants"]
    C --> E["TB-Profiler 7.0.1: lineage and resistance"]
    D --> F["Manual interpretation: raw VCF and pileup checks of low-frequency calls"]
    E --> F
    F --> G["Comparison across isolates"]
```

Sample 004-2 was also run through TB-Profiler 4.0.3 by hand (see below).

## Pipeline (sample 004-2)

| # | Step | Tool | Result |
|---|------|------|--------|
| 1 | Raw read QC | FastQC | Read 1: 5,319,145 reads, 66% GC, good quality, small adapter signal at read ends |
| 2 | Trimming | fastp 1.4.0 | 93.2% of pairs kept (4,958,101); Q30 rose from ~86% to 90.6%; duplication 0.56%; ~220x coverage |
| 3 | Alignment and variant calling | Snippy 5.0.0 | 1,442 raw calls, 1,088 filtered SNPs; 587 low-coverage regions masked (~2% of genome) |
| 4 | Lineage and resistance | TB-Profiler 4.0.3 (database Nov 2021) | Lineage 4.4.1.1.1, median depth 188x, genotypic MDR |
| 5 | Cross-check | grep on Snippy `snps.tab` | All five resistance mutations below confirmed |
| 6 | Re-run, newer version | TB-Profiler 7.0.1 (WHO v3 catalogue) | Lineage 4.4.1.1.1, median depth 179x, MDR-TB |

## Results: sample 004-2

**Resistance mutations confirmed by TB-Profiler 4.0.3, TB-Profiler 7.0.1 and Snippy**

| Gene | Mutation | Drug |
|------|----------|------|
| rpoB | S450L | Rifampicin (also rifapentine in v7) |
| katG | S315T | Isoniazid (labelled high-level in v7) |
| embB | M306V | Ethambutol |
| pncA | Y34D | Pyrazinamide |
| rpsL | K43R | Streptomycin |

Rifampicin plus isoniazid resistance makes this isolate **multidrug-resistant (MDR)** genotypically. No fluoroquinolone, bedaquiline, linezolid or delamanid resistance is called by either version.

**Not claimed: rrs n.1402C>A (aminoglycosides)**

TB-Profiler 4.0.3 reports this at an estimated fraction of ~0.11 and calls amikacin, kanamycin and capreomycin resistance from it. I do not claim it, because:

- Snippy did not keep it in the filtered `snps.vcf`.
- In the unfiltered `snps.raw.vcf` the alternate allele is supported by only 5 of 53 reads, the genotype is 0/0 and QUAL is ~0. The alternate reads show pairing and strand bias.
- The rRNA genes have low depth in this run (median ~42x for rrs and ~26x for rrl, against ~150-250x for most other genes), and many scattered low-frequency (~9-30%) variants appear across rrs and rrl. This points to mismapped reads or contamination rather than true heteroresistance.
- TB-Profiler 7.0.1 lists the variant under "QC failed variants" (fraction 0.106, depth 47) and makes no aminoglycoside call.

**Not resistance:** gyrA E21Q, S95T and G668D are common lineage 4 background polymorphisms. TB-Profiler 4.0.3 leaves fluoroquinolones uncalled and 7.0.1 classifies them as not associated with resistance.

## TB-Profiler 4.0.3 vs 7.0.1 (sample 004-2)

| Feature | 4.0.3 | 7.0.1 |
|---------|-------|-------|
| Mutation database | Nov 2021 | WHO v3 catalogue |
| Lineage | 4.4.1.1.1 | 4.4.1.1.1 |
| Median depth | 188x | 179x |
| Overall call | MDR | MDR-TB |
| Rifampicin, isoniazid, ethambutol, pyrazinamide, streptomycin | Resistant | Resistant (same mutations) |
| rrs n.1402C>A | Called: amikacin, kanamycin, capreomycin resistant | QC failed, no aminoglycoside call |

Differences come from both the software version and the mutation catalogue, which were changed together, so they cannot be separated here.

## Comparison of three isolates

The two extra isolates are read pairs from Zenodo record 5911437 (ENA lists both as *Mycobacterium tuberculosis*). They were run with the Snakemake workflow below, using TB-Profiler 7.0.1 only. For 004-2 the workflow reproduced the manual `snps.tab` and TB-Profiler 7 report exactly.

| | 004-2 | ERR2704678 | ERR5987300 |
|---|---|---|---|
| Lineage (TB-Profiler 7.0.1) | 4.4.1.1.1 (Euro-American) | 3 (East-African-Indian) | 2.2.1 (East-Asian, Beijing) |
| Read pairs after fastp (kept) | 4,958,101 (93.2%) | 1,675,041 (96.8%) | 1,425,298 (93.3%) |
| Q30 after trimming | ~91% | ~89% | ~83% |
| fastp duplication rate | 0.6% | 3.7% | 10.8% |
| Reads mapped (Snippy BAM) | 96.3% | 99.3% | 99.1% |
| Median depth (TB-Profiler 7.0.1) | 179x | 90x | 50x |
| Filtered SNPs (Snippy) | 1,088 | 1,218 | 1,174 |
| TB-Profiler 7.0.1 overall call | MDR-TB | Susceptible | Pre-XDR-TB |
| Call reported here | MDR | No resistance mutations | MDR; fluoroquinolone resistance not claimed (see below) |

SNP counts are against the ancestral reference and mainly reflect lineage, not resistance. gyrA E21Q, S95T and G668D appear in all three isolates and are classed as not associated with resistance.

**Resistance mutations by isolate (confirmed in both TB-Profiler 7.0.1 and Snippy's filtered calls)**

| Isolate | Mutations |
|---|---|
| 004-2 | rpoB S450L, katG S315T, embB M306V, pncA Y34D, rpsL K43R |
| ERR2704678 | none reported |
| ERR5987300 | rpoB S450L, inhA c.-777C>T (low-level isoniazid, also ethionamide), embB M306V, pncA D8N |

**Not claimed: gyrA S91P in ERR5987300 (fluoroquinolones)**

TB-Profiler 7.0.1 reports this variant as resistance-associated, and the "Pre-XDR-TB" label depends on it. I do not claim it, because:

- In the unfiltered `snps.raw.vcf` the alternate allele has 10 supporting reads against 56 for the reference (about 15%), the genotype is 0/1 and QUAL is ~0.08. For comparison, rpoB S450L in the same file is 35/35 alternate reads, genotype 1/1.
- Snippy did not keep it in the filtered `snps.vcf`, while the other four resistance mutations above are present there.

A pileup of this position shows the 10 alternative reads split evenly across strands (5 forward, 5 reverse) and all 68 reads at mapping quality 60, so there is no sign of a mapping or strand artefact. It is consistent with a minority subpopulation (mixed infection or heteroresistance) or with contamination, which short-read data at about 50x cannot tell apart, so it is left unresolved.

**Depth note:** ERR5987300 has the lowest depth (50x) and the highest duplication rate. Snippy removes duplicate reads (`samtools markdup -r` in its log), which explains part of the difference between its raw depth and the TB-Profiler depth; I have not investigated the rest. The fixed resistance mutations are well covered, but the read counts behind the gyrA fraction are small.

## Snakemake workflow

`Snakefile` and `config.yaml` run FastQC, fastp, Snippy and TB-Profiler 7.0.1 for every sample listed in `config.yaml`. Outputs go to `results_wf/` (not tracked in git).

```yaml
samples:
  - 004-2
  - ERR2704678
  - ERR5987300
ref_gbk: data/Mycobacterium_tuberculosis_ancestral_reference.gbk
outdir: results_wf
threads: 4
tbprof_env_bin: $HOME/miniforge3/envs/tbprof7/bin   # bin folder of the env with TB-Profiler 7.0.1
```

Reads must be named `data/<sample>_1.fastq.gz` and `data/<sample>_2.fastq.gz`.

```bash
mamba activate tbvar
snakemake -n --cores 4 --rerun-triggers mtime   # dry run
snakemake --cores 4 --rerun-triggers mtime      # run
```

After editing `config.yaml`, a plain `snakemake -n` may want to re-run TB-Profiler because the stored parameters changed; `--rerun-triggers mtime` re-runs only jobs with missing outputs. The two extra isolates took about 28 minutes on 4 cores.

## Repository contents

```
Snakefile, config.yaml   workflow and its settings
envs/                    conda environment files with pinned tool versions
results/
  qc_raw/            FastQC reports (raw reads), all three isolates
  trimmed/           fastp reports (HTML, JSON), all three isolates
  snippy_004-2/      snps.vcf, snps.tab (filtered variants)
  snippy_ERR2704678/ snps.vcf, snps.tab
  snippy_ERR5987300/ snps.vcf, snps.tab
  tbprofiler_v4/     TB-Profiler 4.0.3 report for 004-2 (txt, csv, json) and VCF/BCF files
  tbprofiler_v7/     TB-Profiler 7.0.1 reports (txt, csv, json) and VCFs, all three isolates
```

Raw FASTQ files and BAM alignments are **not** included because of their size (see `.gitignore`).

## Reproducing the analysis

Download the sample reads, ancestral reference (`.gbk`) and H37Rv annotation from Zenodo record 3960260 into `data/`. For the extra isolates, download the two read files of each run from Zenodo record 5911437 and save them as `data/<run>_1.fastq.gz` and `data/<run>_2.fastq.gz` (the record names them `_R1`/`_R2`; ERR5987300 uses `.R1`/`.R2`), then check them against the MD5 sums listed on the record. To run everything, create the three environments below, then use the workflow above.

The files in `envs/` pin the main tools only, not every dependency, so they approximate the original environments.

The manual commands for sample 004-2 are:

```bash
# environment 1: QC, trimming, variant calling
mamba env create -f envs/tbvar.yaml
mamba activate tbvar

mkdir -p results/qc_raw results/trimmed
fastqc -t 4 --outdir results/qc_raw data/004-2_1.fastq.gz data/004-2_2.fastq.gz

fastp -i data/004-2_1.fastq.gz -I data/004-2_2.fastq.gz \
  -o results/trimmed/004-2_1.trim.fastq.gz -O results/trimmed/004-2_2.trim.fastq.gz \
  --detect_adapter_for_pe --cut_tail -W 4 -M 20 -l 50 -w 4 \
  -h results/trimmed/fastp_004-2.html -j results/trimmed/fastp_004-2.json

snippy --cpus 4 --ram 4 --outdir results/snippy_004-2 \
  --ref data/Mycobacterium_tuberculosis_ancestral_reference.gbk \
  --R1 results/trimmed/004-2_1.trim.fastq.gz --R2 results/trimmed/004-2_2.trim.fastq.gz

# environment 2: TB-Profiler 4.0.3
mamba env create -f envs/tbprof.yaml
mamba activate tbprof
mkdir -p results/tbprofiler_v4
tb-profiler profile --read1 results/trimmed/004-2_1.trim.fastq.gz \
  --read2 results/trimmed/004-2_2.trim.fastq.gz \
  --prefix 004-2 --dir results/tbprofiler_v4 --txt --csv --threads 4

# environment 3: TB-Profiler 7.0.1
mamba env create -f envs/tbprof7.yaml
mamba activate tbprof7
mkdir -p results/tbprofiler_v7
tb-profiler profile --read1 results/trimmed/004-2_1.trim.fastq.gz \
  --read2 results/trimmed/004-2_2.trim.fastq.gz \
  --prefix 004-2 --dir results/tbprofiler_v7 --txt --csv --threads 4
```

## Planned work

- Resolve whether the low-frequency gyrA S91P reads in ERR5987300 come from a mixed infection, heteroresistance or contamination
  
## Tools and citations

FastQC, fastp, Snippy, TB-Profiler, Snakemake. If you use TB-Profiler, cite:

- Coll, F. et al. Rapid determination of anti-tuberculosis drug resistance from whole-genome sequences. *Genome Medicine* 7, 51 (2015).
- Phelan, J.E. et al. Integrating informatics tools and portable sequencing technology for rapid detection of resistance to anti-tuberculous drugs. *Genome Medicine* 11, 41 (2019).
- Phelan, J.E. et al. Updated TB-Profiler: enhanced genotypic antimicrobial resistance prediction and relatedness analysis powered by a database of over 171,000 Mycobacterium tuberculosis genomes. *Genome Medicine* (2026).
