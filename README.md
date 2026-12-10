## Setup

Already performed: 

```
# first time developing the project
pixi init
pixi project channel add conda-forge
pixi project channel add bioconda
pixi config set --local run-post-link-scripts insecure
pixi add snakemake snakemake-executor-plugin-slurm

# ... various installation steps ...
```

To set up for subsequent runs:

```
pixi shell

snakemake --executor slurm --default-resources slurm_partition=main --retries 1 --latency-wait 22 --jobs 100 -kpn

```

If running on old amarel:

```
# add to pixi.toml
[system-requirements]
libc = { family = "glibc", version = "2.17" }
```