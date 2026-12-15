process BEDTOOLS_BIGWIG {
    tag "${meta.id}"

    input:
    tuple val(meta), path(bam), path(bai)
    tuple path(fasta), path(fai)

    output:
    // Optional because a sample with no aligned coverage has no track to
    // draw: bedGraphToBigWig cannot build one from an empty bedGraph. That is
    // a valid result, not an error. Real tool failures still fail the task,
    // as `set -euo pipefail` makes the script exit non-zero.
    tuple val(meta), path("${meta.id}.bw"), emit: bigwig, optional: true
    // Always written, and only once everything above has succeeded, so the
    // pipeline has a record of every sample: a track written, or skipped.
    tuple val(meta), path("${meta.id}.bigwig_status.tsv"), emit: status

    script:
    """
    set -euo pipefail
    cut -f1,2 ${fai} > chrom_sizes
    bedtools genomecov -ibam ${bam} -bg | sort -k1,1 -k2,2n > coverage.bg
    records=\$(wc -l < coverage.bg | tr -d ' ')
    if [ "\$records" -gt 0 ]; then
        bedGraphToBigWig coverage.bg chrom_sizes ${meta.id}.bw
        status=written
    else
        echo "No coverage records for ${meta.id}: skipping bigwig"
        status=skipped_zero_coverage
    fi
    printf 'sample\\tstatus\\tbedgraph_records\\n%s\\t%s\\t%s\\n' \\
        '${meta.id}' "\$status" "\$records" > ${meta.id}.bigwig_status.tsv
    """

    stub:
    """
    touch ${meta.id}.bw
    printf 'sample\\tstatus\\tbedgraph_records\\n%s\\t%s\\t%s\\n' \\
        '${meta.id}' written 0 > ${meta.id}.bigwig_status.tsv
    """
}
