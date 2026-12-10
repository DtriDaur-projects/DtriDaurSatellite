rule trf:
    """
    recommended params from https://tandem.bu.edu/trf/help
    """
    input:
        g = rules.get_asms.output.fa,
    output:
        directory("results/trf/{species}/"),
    resources:
        mem_mb=16000,
        runtime=120,
        cpus_per_task=1,
    log:
        "results/logs/trf/{species}.log",
    shell:
        """
        mkdir -p {output}
        cp {input.g} {output}/genome.fa
        cd {output}
        trf genome.fa 2 7 7 80 10 50 500 -f -d || true
        rm genome.fa
        """

rule trf2bed:
    """
    https://github.com/Benson-Genomics-Lab/TRF/issues/12
    """
    input:
        rules.trf.output,
    output:
        bed = "results/trf/{species}.trf.bed",
        bed3 = "results/trf/{species}.trf.bed3",
    resources:
        mem_mb=6000,
        runtime=10,
        cpus_per_task=1,
    shell:
        """
        awk -v OFS='\t' '$1 == "Sequence:" {{fa = $2; next}} ; NF == 15 {{print fa, $1, $2, $14, "1", "."}}' {input}/*dat > {output.bed}
        cut -f 1-3 {output.bed} > {output.bed3}
        """