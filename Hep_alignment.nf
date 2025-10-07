// defining parameters
params.inDir = "${projectDir}/Data"
params.outDir = "${projectDir}/Output"
params.storeDir = "${projectDir}/Cache"
params.accession = "M21012" //Takes an NCBI GenBank accession as commandline parameter, default is M21012

// processes
process downloadFile {
    storeDir params.storeDir
    output:
        path "${params.accession}.fasta"
    """
    wget "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=nuccore&id=${params.accession}&rettype=fasta&retmode=text" -O ${params.accession}.fasta
    """
}

process combineFiles {
    publishDir params.outDir, mode: "copy", overwrite:true
    input:
        path fastafiles
    output:
        path "${params.accession}_combined.fasta"

    """
    cat *.fasta > ${params.accession}_combined.fasta
    """
}

process align {
    storeDir params.storeDir
    container "https://depot.galaxyproject.org/singularity/mafft%3A7.525--h031d066_1"
    input:
        path fastafile
    output:
        path "${params.accession}_align.fasta"
    """
    mafft ${fastafile} > ${params.accession}_align.fasta
    """
}

process trim {
    publishDir params.outDir, mode: "copy", overwrite:true
    container "https://depot.galaxyproject.org/singularity/trimal%3A1.5.0--h9948957_2"
    input:
        path fastafile
    output:
        path "${params.accession}_report.html"
    """
    trimal -in ${fastafile} -htmlout ${params.accession}_report.html -automated1
    """

}

// workflow
workflow {
c_reference = downloadFile() 
c_sequences = channel.fromPath("${params.inDir}/*.fasta") 
c_combined = c_reference.concat(c_sequences)| collect | combineFiles
c_align=align(c_combined)
c_trim= trim(c_align)

}