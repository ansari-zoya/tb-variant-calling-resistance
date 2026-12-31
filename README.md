# M. tuberculosis variant calling and drug-resistance profiling

Whole-genome sequencing analysis of one *Mycobacterium tuberculosis* isolate (sample **004-2**): quality control, read trimming, variant calling, lineage assignment and genotypic drug-resistance profiling, with two versions of TB-Profiler compared.

> **Learning project.** This uses a public tutorial sample (Galaxy training data, Zenodo record [3960260](https://zenodo.org/record/3960260)). It is **not a clinical report** and must not be used for treatment decisions.

## Pipeline

| # | Step | Tool | Result |
|---|------|------|--------|
| 1 | Raw read QC | FastQC | Read 1: 5,319,145 reads, 66% GC, good quality, small adapter signal at read ends |
| 2 | Trimming | fastp 1.4.0 | 93.2% of pairs kept (4,958,101); Q30 rose from ~87% to 90.7%; duplication 0.56%; ~220x coverage |
| 3 | Alignment and variant calling | Snippy 5.0.0 | 1,442 raw calls, 1,088 filtered SNPs; 587 low-coverage regions masked (~2% of genome) |
| 4 | Lineage and resistance | TB-Profiler 4.0.3 (database Nov 2021) | Lineage 4.4.1.1.1, median depth 188x, genotypic MDR |
| 5 | Cross-check | grep on Snippy `snps.tab` | All five resistance mutations below confirmed |
| 6 | Re-run, newer version | TB-Profiler 7.0.1 (WHO v3 catalogue) | Lineage 4.4.1.1.1, median depth 179x, MDR-TB |

## Results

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

## TB-Profiler 4.0.3 vs 7.0.1

| Feature | 4.0.3 | 7.0.1 |
|---------|-------|-------|
| Mutation database | Nov 2021 | WHO v3 catalogue |
| Lineage | 4.4.1.1.1 | 4.4.1.1.1 |
| Median depth | 188x | 179x |
| Overall call | MDR | MDR-TB |
| Rifampicin, isoniazid, ethambutol, pyrazinamide, streptomycin | Resistant | Resistant (same mutations) |
| rrs n.1402C>A | Called: amikacin, kanamycin, capreomycin resistant | QC failed, no aminoglycoside call |

Differences come from both the software version and the mutation catalogue, which were changed together, so they cannot be separated here.

## Repository contents

```
results/
  qc_raw/            FastQC reports (raw reads)
  trimmed/           fastp report (HTML, JSON)
  snippy_004-2/      snps.vcf, snps.tab (filtered variants)
  tbprofiler_v4/     TB-Profiler 4.0.3 report (txt, csv, json) and VCF/BCF files
  tbprofiler_v7/     TB-Profiler 7.0.1 report (txt, csv, json) and VCF
```

Raw FASTQ files and BAM alignments are **not** included because of their size (see `.gitignore`).

## Reproducing the analysis

Download the sample reads, ancestral reference (`.gbk`) and H37Rv annotation from Zenodo record 3960260 into `data/`, then:

```bash
# environment 1: QC, trimming, variant calling
mamba create -n tbvar -c conda-forge -c bioconda fastqc fastp multiqc snippy snakemake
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
mamba create -n tbprof -c conda-forge -c bioconda tb-profiler
mamba activate tbprof
mkdir -p results/tbprofiler_v4
tb-profiler profile --read1 results/trimmed/004-2_1.trim.fastq.gz \
  --read2 results/trimmed/004-2_2.trim.fastq.gz \
  --prefix 004-2 --dir results/tbprofiler_v4 --txt --csv --threads 4

# environment 3: TB-Profiler 7.0.1
mamba create -n tbprof7 -c conda-forge -c bioconda tb-profiler=7.0.1
mamba activate tbprof7
mkdir -p results/tbprofiler_v7
tb-profiler profile --read1 results/trimmed/004-2_1.trim.fastq.gz \
  --read2 results/trimmed/004-2_2.trim.fastq.gz \
  --prefix 004-2 --dir results/tbprofiler_v7 --txt --csv --threads 4
```

## Planned work

- Add more isolates for a comparison table
- Wrap the pipeline in a Snakemake workflow

## Tools and citations

FastQC, fastp, Snippy, TB-Profiler. If you use TB-Profiler, cite:

- Coll, F. et al. Rapid determination of anti-tuberculosis drug resistance from whole-genome sequences. *Genome Medicine* 7, 51 (2015).
- Phelan, J.E. et al. Integrating informatics tools and portable sequencing technology for rapid detection of resistance to anti-tuberculous drugs. *Genome Medicine* 11, 41 (2019).
- Phelan, J.E. et al. Updated TB-Profiler: enhanced genotypic antimicrobial resistance prediction and relatedness analysis powered by a database of over 171,000 Mycobacterium tuberculosis genomes. *Genome Medicine* (2026).
