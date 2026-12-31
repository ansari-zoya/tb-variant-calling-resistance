configfile: "config.yaml"

SAMPLES = config["samples"]
OUT = config["outdir"]
THREADS = config["threads"]


rule all:
    input:
        expand(OUT + "/qc_raw/{sample}_1_fastqc.html", sample=SAMPLES),
        expand(OUT + "/qc_raw/{sample}_2_fastqc.html", sample=SAMPLES),
        expand(OUT + "/trimmed/fastp_{sample}.html", sample=SAMPLES),
        expand(OUT + "/snippy/{sample}/snps.vcf", sample=SAMPLES),
        expand(OUT + "/tbprofiler_v7/{sample}/results/{sample}.results.txt", sample=SAMPLES),


rule fastqc:
    input:
        r1="data/{sample}_1.fastq.gz",
        r2="data/{sample}_2.fastq.gz",
    output:
        h1=OUT + "/qc_raw/{sample}_1_fastqc.html",
        h2=OUT + "/qc_raw/{sample}_2_fastqc.html",
        z1=OUT + "/qc_raw/{sample}_1_fastqc.zip",
        z2=OUT + "/qc_raw/{sample}_2_fastqc.zip",
    params:
        outdir=OUT + "/qc_raw",
    threads: THREADS
    shell:
        "fastqc -t {threads} --outdir {params.outdir} {input.r1} {input.r2}"


rule fastp:
    input:
        r1="data/{sample}_1.fastq.gz",
        r2="data/{sample}_2.fastq.gz",
    output:
        t1=OUT + "/trimmed/{sample}_1.trim.fastq.gz",
        t2=OUT + "/trimmed/{sample}_2.trim.fastq.gz",
        html=OUT + "/trimmed/fastp_{sample}.html",
        json=OUT + "/trimmed/fastp_{sample}.json",
    threads: THREADS
    shell:
        "fastp -i {input.r1} -I {input.r2} -o {output.t1} -O {output.t2} "
        "--detect_adapter_for_pe --cut_tail -W 4 -M 20 -l 50 -w {threads} "
        "-h {output.html} -j {output.json}"


rule snippy:
    input:
        t1=OUT + "/trimmed/{sample}_1.trim.fastq.gz",
        t2=OUT + "/trimmed/{sample}_2.trim.fastq.gz",
        ref=config["ref_gbk"],
    output:
        vcf=OUT + "/snippy/{sample}/snps.vcf",
        tab=OUT + "/snippy/{sample}/snps.tab",
    params:
        outdir=OUT + "/snippy/{sample}",
    threads: THREADS
    shell:
        "snippy --cpus {threads} --ram 4 --force --outdir {params.outdir} "
        "--ref {input.ref} --R1 {input.t1} --R2 {input.t2}"


rule tbprofiler:
    input:
        t1=OUT + "/trimmed/{sample}_1.trim.fastq.gz",
        t2=OUT + "/trimmed/{sample}_2.trim.fastq.gz",
    output:
        txt=OUT + "/tbprofiler_v7/{sample}/results/{sample}.results.txt",
    params:
        outdir=OUT + "/tbprofiler_v7/{sample}",
        envbin=config["tbprof_env_bin"],
    threads: THREADS
    shell:
        'export PATH="{params.envbin}:$PATH"; '
        "tb-profiler profile --read1 {input.t1} --read2 {input.t2} "
        "--prefix {wildcards.sample} --dir {params.outdir} --txt --csv "
        "--threads {threads}"
