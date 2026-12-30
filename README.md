# M. tuberculosis variant calling and drug-resistance profiling

Whole-genome sequencing analysis of one *Mycobacterium tuberculosis* isolate (sample **004-2**): quality control, read trimming, variant calling, lineage assignment and genotypic drug-resistance profiling.

> **Learning project.** This uses a public tutorial sample (Galaxy training data, Zenodo record [3960260](https://zenodo.org/record/3960260)). It is **not a clinical report** and must not be used for treatment decisions.

## Pipeline

| # | Step | Tool | Result |
|---|------|------|--------|
| 1 | Raw read QC | FastQC | Read 1: 5,319,145 reads, 66% GC, good quality, small adapter signal at read ends |
| 2 | Trimming | fastp 1.4.0 | 93.2% of pairs kept (4,958,101); Q30 rose from ~87% to 90.7%; duplication 0.56%; ~220x coverage |
| 3 | Alignment and variant calling | Snippy 5.0.0 | 1,442 raw calls, 1,088 filtered SNPs; 587 low-coverage regions masked (~2% of genome) |
| 4 | Lineage and resistance | TB-Profiler 4.0.3 | Lineage 4.4.1.1.1, median depth 188x, genotypic MDR |
| 5 | Cross-check | grep on Snippy `snps.tab` | All five resistance mutations below confirmed |

## Results

**Resistance mutations confirmed by both TB-Profiler and Snippy**

| Gene | Mutation | Drug |
|------|----------|------|
| rpoB | S450L | Rifampicin |
| katG | S315T | Isoniazid |
| embB | M306V | Ethambutol |
| pncA | Y34D | Pyrazinamide |
| rpsL | K43R | Streptomycin |

Rifampicin plus isoniazid resistance makes this isolate **multidrug-resistant (MDR)** genotypically.

**Uncertain, not claimed: rrs n.1402C>A (aminoglycosides)**

TB-Profiler 4.0.3 reports this at an estimated fraction of ~0.11 and calls amikacin, kanamycin and capreomycin resistance from it. I do not claim it, because:

- Snippy did not keep it in the filtered `snps.vcf`.
- In the unfiltered `snps.raw.vcf` the alternate allele is supported by only 5 of 53 reads, the genotype is 0/0 and QUAL is ~0.
- The alternate reads show pairing and strand bias, and many other scattered low-frequency (~9-30%) variants appear across rrs and rrl, which points to mismapped reads or contamination rather than true heteroresistance.

**Not resistance:** gyrA E21Q, S95T and G668D are common lineage 4 background polymorphisms. TB-Profiler leaves fluoroquinolones uncalled.

**Limitation:** the TB-Profiler 4.0.3 mutation database is dated November 2021. A comparison with a newer TB-Profiler version is planned.

## Repository contents

```
results/
  qc_raw/            FastQC reports (raw reads)
  trimmed/           fastp report (HTML, JSON)
  snippy_004-2/      snps.vcf, snps.tab (filtered variants)
  tbprofiler_v4/     TB-Profiler report (txt, csv, json) and VCF/BCF files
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

# environment 2: resistance profiling
mamba create -n tbprof -c conda-forge -c bioconda tb-profiler
mamba activate tbprof
mkdir -p results/tbprofiler_v4
tb-profiler profile --read1 results/trimmed/004-2_1.trim.fastq.gz \
  --read2 results/trimmed/004-2_2.trim.fastq.gz \
  --prefix 004-2 --dir results/tbprofiler_v4 --txt --csv --threads 4
```

## Planned work

- Re-run with a current TB-Profiler release (separate environment) and compare against the 4.0.3 report
- Add more isolates for a comparison table
- Wrap the pipeline in a Snakemake workflow

## Tools and citations

FastQC, fastp, Snippy, TB-Profiler. If you use TB-Profiler, cite:

- Coll, F. et al. Rapid determination of anti-tuberculosis drug resistance from whole-genome sequences. *Genome Medicine* 7, 51 (2015).
- Phelan, J.E. et al. Integrating informatics tools and portable sequencing technology for rapid detection of resistance to anti-tuberculous drugs. *Genome Medicine* 11, 41 (2019).
