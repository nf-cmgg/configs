nextflow.enable.types = true

params {
    input: Path = "${projectDir}/samplesheet.yaml"
}

workflow {
    main:
    def input_records: Channel = channel.fromList(new groovy.yaml.YamlSlurper().parseText(params.input.text) as List)
        .map { m ->
            record(m)
        }

    output = PREPROCESSING(input_records)

    publish:
    out = output
}

output {
    out {
        path ""
    }
}

process PREPROCESSING {
    tag samplename

    input:
    record(
        samplename: String,
        aligner: Object?,
        test_settings: TestSettings?
    )

    output:
    files("*")

    script:
    def files: List<String> = []
    files = files + define_standard_output(samplename, aligner, test_settings?.lanes ?: 1)

    """
    for f in ${files.join(' ')}
    do
        install -Dv /dev/null \$f
    done
    """
}

record TestSettings {
    lanes: Integer?
}

def define_standard_output(
    samplename: String,
    aligner: Object,
    lanes: Integer = 1
) {
    def files: List<String> = []
    if (aligner == false || aligner == "false") {
        (1..lanes).each { lane ->
            files = files + [
                "${samplename}_R1_00${lane}.fastq.gz",
                "${samplename}_R2_00${lane}.fastq.gz"
            ]
        }
    } else {
        files = files + [
            "${samplename}.cram",
            "${samplename}.cram.crai"
        ]
    }
    return files
}
