# Binning_wf

**Scientific Purpose**: `Binning_wf` is metagenomic binning software and wrapper script that contains 

1) preprocessing steps to get the main input files (assembled scaffolds or contigs, cleaned reads) should you not have those already.
2) the core workflow, which assembles, refines, quality-checks and assigns taxonomy to metagenome-assembled-genomes (MAGs), or bins. This workflow is suited to assemble high-quality microbial (archaeal, bacterial) genomes from high-throughput sequencing data (metagenomics).

The software requirements are, for each sample, assembled scaffolds, reads, and annotated scaffolds, and bins them.

You can also start with raw paired-end FASTQ reads and run the preprocessing steps to obtains the trimmed reads, assembled scaffolds, and annotated scaffolds.

**Computing Technologies**: This is a DAGman workflow that is built to run on the [Center for High-Throughput Computing](https://chtc.cs.wisc.edu/). Therefore, it uses HTCondor to automatically identify remote machines into which each "job" can be run simultaneously. This enables us to scale analyses across hundreds of samples. HTcondor keep tracks of all logs for troubleshooting error message, standard outputs, and job submissions logs.

Biologically, it was important that this pipeline performs all-vs-all mapping for each samples, which has been benchmarked to show that methods results in a higher number of mags, and of higher quality when compared to mapping to 1 sample only. We designed this DAGman workflow such that it would manage job submission and remove unecessary files from `/staging` accordingly to save disk space. This workflow utilizes Docker/Apptainer container images for reproducibility.

**Intended users**: The intended users are researchers who have metagenomics paired-end sequencing data (bulk environmental dna) and would like to reconstruct medium and high-quality genomes from those datasets. This worfklow will be especially useful if you have many samples to process. You can save time by processing all your samples as the same time and automating job submissions, and all the inputs/outputs. 

# Workflow design
![Blank diagram](./binning_wf.png)

# Description of files in this directory
- `/scripts`: `.sh` and `.sub` file for the core workflow
- `/scripts/preprocessing` : `.sh` and `.sub` files for preprocessing the data
- `/scripts/recipes/`: Definition files to create containers (optional)
	- Bowtie v.2.5.4 
	- Metabat2 version 2:2.17 (Bioconda); 2024-06-20T09:50:37 
	- MaxBin 2.2.7 
	- DAS Tool 1.1.7 
	- CheckM2 v.1.1.0
	- GTDB-tk v2.8.0 with GTDB database release 232 

> [!NOTE]  
> As of May 2025, it is no longer necessary to build the software container yourselves. The line `container_image` of each submit file either pulls an image available on DockerHub **or** one from the UW-Madison GitLab Container registry. 
> The databases in /projects are now also available to the campus community: https://bioinformatics.bact.wisc.edu/databases/
- `/tests`: contains a bash script to download data from the CAMI benchmark dataset, if you'd like to try out the whole workflow on test data before running your own.
- a template DAG is named `binning_wf_template.dag` in this main directory.
- A DAGman configuration file is named `dagman.dag`.
- Two helper scripts are provided to edit the template for you to run the script.
	- `create_custom_dag.sh` is a bash script that creates multiple dag for each of your samples.
	- `create_main_dag.sh` is a bash script that creates a "super dag" to run all your "individual dags" at once, given the configuration in dagman.dag.


# Quick-start guide
## Preparing input files & folder directory

You will first need access to a `/staging/n/netid` folder. For more information about /staging folders, please visit: https://chtc.cs.wisc.edu/uw-research-computing/file-avail-largedata . The `/staging` folder will be used for the large genomic input files, and the large genomic output files. 

There is a link on that page to request a quota change. In your staging quota request form, please consider your input files (how many samples will you have, have the size of all your reads and assembled data, as well as your output files)

> [!IMPORTANT]
> How many space should you request in your staging folder?
> The `tests` folder includes an example dataset from the CAMI, which includes 20 samples of approx 5GB per sample. The actual disk space needed for this workflow is:
> - raw reads: 95GB (approx 2.5GB/reads or 5GB per sample)
> - assemblies: 138GB (full zipped folder of assemblies)
> - clean reads: 88GB (host-removed)
> - annotations (both options for annotations from assembled scaffolds or contigs): 20GB
> - binning_wf output (all samples): 16GB
> Total: 357GB
>
> To estimate the size to request for your staging folder (at least): 4 x initial raw reads size.
> For example, if you have 40 samples and each sample is 10GB/sample -> 400GB x 4 =  1600GB
>
> Don't forget to export the files out of CHTC's staging space once you are done with your project, since it's not a back-up location.
>
> Also see the note below about what should be included in your sample_list.txt in **Step 3** of the **Instructions** section, this can help you determine if you need to work on all the samples at once, or work on them in batches and move files in/out of staging as needed.

## Optional : Preprocessing

Go to the [readme](./scripts/preprocessing/README.md) page under the Preprocessing folder to learn how to preprocess your data. 
If you use the scripts in that folder, your data will be organized this way, which is the expected folder structure needed to run the rest of the `binning_wf` workflow.

The expected file organization is:
```
/staging/n/netID
/staging/n/netID/preprocessing/assembly/${sample}_scaffolds.fasta
/staging/n/netID/preprocessing/assembly/reads/${sample}_R.non.host.R{1,2}.fastq.gz # [both directions]
```
From the access point, the variable `$STAGING` is already set to be `/staging/n/netid` and corresponds to your specific netid staging folder.

The `binning_wf` expects this exact folder structure to access the assembled data, cleaned up reads, and faa files.

## Instructions

1. Log into CHTC
2. Clone (download) this directory and cd into it, make the .sh script executable (note that we are using the `testing` branch)
```
git clone https://github.com/UW-Madison-Bacteriology-Bioinformatics/binning_wf.git --branch testing
cd binning_wf
chmod +x scripts/*.sh
chmod +x scripts/preprocessing/*.sh
```

3. Create a list of samples named `sample_list.txt`.

>[!WARNING]
> What should go in your `sample_list.txt` file? The sample list will be used for all-vs-all mapping in the first step of the pipeline. Scientifically speaking, we prefer to map all-vs-all samples that correspond to the same ecological group (splitting samples by where in the water column they occur, some kind of important soil characteristics, etd.). The idea is to use differential coverage across samples of a similar type to better bin low-abundance or hard to bin genomes.
> Therefore when you make a list, you can make a list for each group. for example, if you have 1 sample list for Depth1-5m, Depth6-10m, and Depth11-lower, you will run binning_wf 3 times.

```
nano sample_list.txt
# write your samples
# save and exit editor
```

4. Use the helper scripts and templates to set up your folder structure, create a .dag for each your samples (called subDAG), and an "ultimate_dag" file that will list all your subDAGs.

Usage: `while IFS= read -r line; do scripts/set_up.sh "$line"; done < sample_list.txt`
   
Usage: `bash create_custom_dag.sh <samples_list> <$STAGING> <minimum length for binning> <scaffolds or contigs?>`

Usage: `bash create_main_dag.sh <list of samples> <output_file>`

For your information, the paths to CheckM and GTDB are:
`/projects/bacteriology_tran_data/checkm2_database/CheckM2_database/uniref100.KO.1.dmnd`
`/projects/bacteriology_tran_data/gtdbtk_v232`
These are available to anyone on CHTC so you don't need to specify them yourself. You also do not need to download these anywhere yourself.

>[!NOTE]
> You must choose a value of >= 1500 for the mininum length. Picking a lower value will throw an error during the metabat2 step.

```
while IFS= read -r line; do scripts/set_up.sh "$line"; done < sample_list.txt

bash create_custom_dag.sh sample_list.txt $STAGING 1500 scaffolds

bash create_main_dag.sh sample_list.txt ultimate_dag_scaffolds_1500.dag

# another example:
#bash create_custom_dag.sh sample_list.txt $STAGING 2000 contigs
#bash create_main_dag.sh sample_list.txt ultimate_dag_contigs_2000.dag

```

5. Create a logs folder for you CHTC log, err and out files.
```
mkdir logs
```

6. Submit your job to chtc like usual!
```
condor_submit_dag ultimate_dag_scaffolds_1500.dag
condor_q -dag -nobatch
```

>[!TIP]
> Check on the status of your job by typing `condor_q -nobatch` to view all the jobs. You can also type `condor_watch_q` for a "live" view of your jobs.

7. MultiQC
   
When the DAG is completed, `cd` into your `/staging/n/netid/binning_wf` folder and check that the expected file outputs are there. We are particularly interested in the folder with the refined bins, the checkm2 quality files under `QA/` and the taxonomic assignment under `taxonomy/`. 

You use the script `multiqc.sub` to summarize all the genome qualities and taxonomies across the samples found in `/staging/n/netid/binning_wf`. Essentially, MultiQC will look for file extensions corresponding to the CheckM2 and GTDB-tk output files and put them all into 1 HTML file that you can interactively explore. 

To use this script, type:
```
condor_submit scripts/multiqc.sub
```

8. Clean up & repeat.

Transfer files out of CHTC to your ResearchDrive once each "set" of bins is complete to save space. Use [Globus](https://www.globus.org/) to do so. 

Transfer at least:

- All the binning_wf output from /staging/n/netid/binning_wf/
- and all the data from /staging/n/netid/preprocessing/
- all the .dag files their intermediate files from your home folder
- all the err/out/log files from your home folder

Once those files are backed-up elsewhere, delete them from your CHTC staging folder and home folder. 

Upload your next batch of data to your staging folder and repeat the process to create your subDAG and mainDAG and use condor_submit_dag. 

# Citations
If you find this software useful, please cite this GitHub Repository
1. Tran, P. Q. (2024). Binning_WF DAGman (Version 0.1) [Computer software]. https://github.com/UW-Madison-Bacteriology-Bioinformatics/binning_wf/

This workflow relies on the following softwares, please cite them as well in your work:
1. Metabat:
Kang DD, Li F, Kirton E, Thomas A, Egan R, An H, Wang Z. MetaBAT 2: an adaptive binning algorithm for robust and efficient genome reconstruction from metagenome assemblies. PeerJ. 2019 Jul 26;7:e7359. doi: 10.7717/peerj.7359. PMID: 31388474; PMCID: PMC6662567.
2. Maxbin2:
Yu-Wei Wu, Blake A. Simmons, Steven W. Singer, MaxBin 2.0: an automated binning algorithm to recover genomes from multiple metagenomic datasets, Bioinformatics, Volume 32, Issue 4, February 2016, Pages 605–607, https://doi.org/10.1093/bioinformatics/btv638
3. DAS_Tool:
Sieber, C.M.K., Probst, A.J., Sharrar, A. et al. Recovery of genomes from metagenomes via a dereplication, aggregation and scoring strategy. Nat Microbiol 3, 836–843 (2018). https://doi.org/10.1038/s41564-018-0171-1
4. CheckM2:
Chklovski, A., Parks, D.H., Woodcroft, B.J. et al. CheckM2: a rapid, scalable and accurate tool for assessing microbial genome quality using machine learning. Nat Methods 20, 1203–1212 (2023). https://doi.org/10.1038/s41592-023-01940-w
5. GTDB-tk v.2.8.0
Pierre-Alain Chaumeil, Aaron J Mussig, Philip Hugenholtz, Donovan H Parks, GTDB-Tk v2: memory friendly classification with the genome taxonomy database, Bioinformatics, Volume 38, Issue 23, 1 December 2022, Pages 5315–5316, https://doi.org/10.1093/bioinformatics/btac672
6. MultiQC:
Ewels P, Magnusson M, Lundin S, Käller M. MultiQC: summarize analysis results for multiple tools and samples in a single report. Bioinformatics. 2016 Oct 1;32(19):3047-8. doi: 10.1093/bioinformatics/btw354. Epub 2016 Jun 16. PMID: 27312411; PMCID: PMC5039924.

# More information
Patricia Q. Tran, ptran5@wisc.edu, University of Wisconsin-Madison
Get Help: 
- For people at UW-Madison, please visit [the departmental bioinformatics research support service main website](bioinformatics.bact.wisc.edu). If you are part of the Department of Bacteriology please make an 1-on-1 individual appointment, others please attend one of my weekly office hours.
- For external people, please submit an issue via the github page.
