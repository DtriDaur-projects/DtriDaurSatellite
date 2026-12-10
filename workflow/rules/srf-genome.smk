rule kmc_for_srf:
    input:
        fa = rules.get_asms.output.fa,
    output:
        pre="results/srf-genome/kmc/{species}.kmc_pre",
        suf="results/srf-genome/kmc/{species}.kmc_suf",
        txt="results/srf-genome/kmc/{species}.count.txt",
    resources:
        mem_mb=24000,
        mem_in_gb=24,
        runtime=60*6,
        cpus_per_task=12,
    threads: 12
    log:
        "results/logs/srf-genome/kmc/{species}.log",
    params:
        pfx = "results/srf-genome/kmc/{species}",
        tmp = "results/srf-genome/kmc/{species}_tmp",
    shell:
        """
        mkdir -p {params.tmp}
        kmc -fm -k151 -t{threads} -m{resources.mem_in_gb} -ci20 -cs100000 {input.fa} {params.pfx} {params.tmp} &> {log}
        rm -r {params.tmp}
        kmc_dump {params.pfx} {output.txt}
        """

rule srf:
    input:
        kmc = rules.kmc_for_srf.output.txt,
        g = rules.get_asms.output.fa,
    output:
        fa="results/srf-genome/srf/{species}.srf.fasta",
    resources:
        mem_mb=10000,
        runtime=10,
        cpus_per_task=1,
    threads: 1
    log:
        "results/logs/srf-genome/srf/{species}.log",
    params:
        bin = config.get("SRF_BIN"),
    shell:
        """
        {params.bin} -p {wildcards.species} {input.kmc} > {output.fa} 2> {log}
        """

rule srf_enlong:
    input:
        fa = rules.srf.output.fa,
    output:
        fa="results/srf-genome/srf/{species}.srf.enlong.fasta",
    resources:
        mem_mb=10000,
        runtime=10,
        cpus_per_task=1,
    threads: 1
    log:
        "results/logs/srf-genome/srf/{species}.enlong.log",
    params:
        utils = config.get("SRFUTILS_JS"),

    shell:
        """
        {params.utils} enlong {input.fa} > {output.fa} 2> {log}
        """

rule srf_annotate:
    input:
        fa = rules.srf_enlong.output.fa,
        g = rules.get_asms.output.fa,
    output:
        bed="results/srf-genome/srf/{species}.srf.bed",
        txt = "results/srf-genome/srf/{species}.srf.txt",
        paf = "results/srf-genome/srf/{species}.srf.paf",
    resources:
        mem_mb=12000,
        runtime=10,
        cpus_per_task=12,
    threads: 12
    params:
        utils = config.get("SRFUTILS_JS"),
    shell:
        """
        minimap2 -c -N1000000 -f100 -r100,100 -t{threads} {input.fa} {input.g} > {output.paf}
        {params.utils} paf2bed {output.paf} > {output.txt}
        cut -f 1,2,3,4,5 {output.txt} > {output.bed}
        """


rule srf_bed2abun:
    """
    https://github.com/lh3/srf/issues/6
    """
    input:
        txt = rules.srf_annotate.output.txt,
        g = rules.get_asms.output.fa,
    output:
        abun="results/srf-genome/srf/{species}.srf.abun.tsv",
    resources:
        mem_mb=10000,
        runtime=10,
        cpus_per_task=1,
    threads: 1
    log:
        "results/logs/srf-genome/srf/{species}.abun.log",
    params:
        utils = config.get("SRFUTILS_JS"),
    shell:
        """
        echo 'ctg\ttotal_len\tmean_pid\tfilt_frac\tunfilt_frac' > {output.abun}
        g=$(grep -v "^>" {input.g} | awk '{{sum += length($0)}} END {{print sum}}') &&
        {params.utils} bed2abun -g $g {input.txt} >> {output.abun} 2> {log}
        """

rule collect_srf_genome:
    input:
        collect(rules.srf_bed2abun.output,species=SPECIES),
        collect(rules.srf_annotate.output,species=SPECIES),