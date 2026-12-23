nextflow.enable.types = true

params {
    input: Path = "${projectDir}/samplesheet.yaml"
}

workflow {

    main:
    def input_records: Channel = channel.fromList(new groovy.yaml.YamlSlurper().parseText(params.input.text) as List)
        .map { m ->
            record(m + [test_settings: record(m.test_settings ?: [:])])
        }

    output = EXOMECNV(input_records)

    publish:
    out = output
}

output {
    out {
        path "test_data/"
    }
}

process EXOMECNV {
    tag sample

    input:
    record(
        sample: String
    )

    output:
    files("*")

    script:
    def files: List<String> = []
    files = files + define_standard_output(sample)

    """
    for f in ${files.join(' ')}
    do
        install -Dv /dev/null \$f
    done
    """
}

def define_standard_output(samplename: String) {
    def files: List<String> = [
        "${samplename}.merged.txt",
        "${samplename}.vcf.gz",
        "${samplename}.vcf.gz.tbi",
        "${samplename}.vep.vcf.gz",
        "${samplename}.vep.vcf.gz.tbi"
    ]
    return files
}
