rule get_asms:
    input:
        fa = lambda wc: config.get("ASSEMBLIES").get(wc.species)
    output:
        fa = "results/final/asm/{species}.fa",
        fai = "results/final/asm/{species}.fa.fai",
    resources:
        runtime=6,
        mem_mb=6000,
        cpus_per_task=1,
    shell:
        """
        cp {input.fa} {output.fa}
        samtools faidx {output.fa}
        """

