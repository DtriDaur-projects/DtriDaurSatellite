
# -------------------------------------------------------------------
# MODDOTPLOT for whole chromosomes/scaffolds/contigs
# -------------------------------------------------------------------

checkpoint split_genome_fa_for_moddotplot:
    input:
        fa = rules.get_asms.output.fa,
    output:
        odir = directory("results/moddotplot/genome/{species}/fastas/"),
    resources:
        mem_mb = 8000,
        runtime = 5,
        cpus_per_task = 1,
    shell:
        """
        mkdir -p {output.odir}
        seqkit split --by-id --by-id-prefix '' -O {output.odir} {input.fa}
        """

# def aggregate_fai_and_sizes_for_moddotplot(wildcards):
#     checkpoint_output = checkpoints.split_genome_fa_for_moddotplot.get(**wildcards).output.odir
#     x = glob_wildcards(os.path.join(checkpoint_output, "{scaffold}.fa"))
#     return expand(checkpoint_output+"/{scaffold}.fasta.{ext}",species=wildcards.species,scaffold=x.scaffold,ext=["fai","sizes"])

# rule aggregate_fai_and_sizes_for_moddotplot:
#     input:
#         aggregate_fai_and_sizes_for_moddotplot,
#     output:
#         touch("results/moddotplot/genome/{species}_sizes_and_fai.done"),
#     shell:
#         "touch {output}"
    

rule split_fasta_index_sizes:
    input:
        "results/moddotplot/genome/{species}/fastas/{scaffold}.fa"
    output:
        fai = "results/moddotplot/genome/{species}/fastas/{scaffold}.fa.fai",
        sizes = "results/moddotplot/genome/{species}/fastas/{scaffold}.fa.sizes",
    shell:
        """
        samtools faidx {input}

        awk '{{print $1,$2}}' {output.fai} | tr ' ' '\t' > {output.sizes}
        """


rule moddotplot:
    """
    note that I enforce a specific window size for scaffolds > 1Mb
    these are the ones I'll likely pay attention to later, and want to be able to compare them easily by eye without worrying about the window size changing
    furthermore, this seems to error out on the small scaffolds when I set a window size 
    see here for others with the same issue:
        https://github.com/marbl/ModDotPlot/issues/31
    """
    input:
        #dir = rules.split_genome_fa_for_moddotplot.output.odir,
        fa = "results/moddotplot/genome/{species}/fastas/{scaffold}.fa",
        sizes = "results/moddotplot/genome/{species}/fastas/{scaffold}.fa.sizes"
    output:
        bed = "results/moddotplot/genome/{species}/res/{scaffold}/{scaffold}.bedpe",
        cooler = "results/moddotplot/genome/{species}/res/{scaffold}/{scaffold}.cooler",
        full_pdf = "results/moddotplot/genome/{species}/res/{scaffold}/{scaffold}_FULL.svg",
        full_png = "results/moddotplot/genome/{species}/res/{scaffold}/{scaffold}_FULL.png",
        hist_pdf = "results/moddotplot/genome/{species}/res/{scaffold}/{scaffold}_HIST.svg",
        hist_png = "results/moddotplot/genome/{species}/res/{scaffold}/{scaffold}_HIST.png",
        tri_pdf = "results/moddotplot/genome/{species}/res/{scaffold}/{scaffold}_TRI.svg",
        tri_png = "results/moddotplot/genome/{species}/res/{scaffold}/{scaffold}_TRI.png",
    params:
        odir = "results/moddotplot/genome/{species}/res/",
    resources:
        mem_mb = 64000,
        runtime = 180,
        cpus_per_task = 1,
    log:
        "results/logs/moddotplot-genome/{species}/{scaffold}.log",
    shell:
        """
        pixi run -e moddotplot moddotplot static -f {input.fa} -o {params.odir} --cooler &> {log} || touch {output}
        touch {log}
        touch {output}
        """

def aggregate_moddotplots(wildcards):
    checkpoint_output = checkpoints.split_genome_fa_for_moddotplot.get(**wildcards).output.odir
    x = glob_wildcards(os.path.join(checkpoint_output, "{scaffold}.fa"))
    scfs = x.scaffold
    #scfs = [j for j in x.scaffold if "Muller" in j or "Y_" in j]
    #print(x)
    return expand("results/moddotplot/genome/{species}/res/{scaffold}/{scaffold}.{ext}",species=wildcards.species,scaffold=scfs,ext=["bedpe"])

rule collect_moddotplots:
    input:
        aggregate_moddotplots,
    output:
        touch("results/moddotplot/genome/{species}.done")
    shell:
        "touch {output}"


# rule moddotplot2cooler:
#     """
#     bc we follow pansnspec, there are #s in the fasta headers
#     so for cooler, we need to remove the header ofeach tsv file, which also has #s
#     and then specify some other random comment char
#     """
#     input:
#         bed = rules.moddotplot.output.bed,
#         dir = rules.split_genome_fa_for_moddotplot.output.odir,
#     output:
#         bg2 = "results/moddotplot/genome/{species}/{scaffold}/{scaffold}.bg2",
#         bins = "results/moddotplot/genome/{species}/{scaffold}/{scaffold}.bins.bed",
#         sizes= "results/moddotplot/genome/{species}/{scaffold}/{scaffold}.sizes",
#         cool = "results/moddotplot/genome/{species}/{scaffold}/{scaffold}.cool",
#     resources:
#         mem_mb = 16000,
#         runtime = 10,
#         cpus_per_task = 1,
#     params:
#         w = config.get("MODDOTPLOT_WINDOW_SIZE"),
#     shell:
#         """
#         tail -n+2 {input.bed} | cut -f 1,2,3 | sort -k 1,1 -k2,2n | uniq > {output.bins}
#         tail -n+2 {input.bed} > {output.bg2}
#         cat {input.dir}/{wildcards.scaffold}.fasta.sizes | tr ' ' '\t' > {output.sizes}
#         num_nucleotides=$(grep -v '^>' {input.dir}/{wildcards.scaffold}.fasta | tr -d '\n' | wc -c)
#         if [ "$num_nucleotides" -ge 1000000 ]; then
#             cooler load --comment-char '=' -f bg2 --count-as-float {output.sizes}:{params.w} {output.bg2} {output.cool}
#         else
#             touch {output.cool}
#         fi
#         """

# rule moddotplot2hic:
#     input:
#         cool = rules.moddotplot2cooler.output.cool,
#     output:
#         hic = "results/moddotplot/genome/{species}/{scaffold}/{scaffold}.hic",
#     resources:
#         mem_mb = 16000,
#         runtime = 10,
#         cpus_per_task = 1,
#     shell:
#         """
#         hictk convert {input.cool} {output.hic}
#         """

