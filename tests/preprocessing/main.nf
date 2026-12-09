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

    output = PREPROCESSING(input_records)
    output = output.mix(CREATE_METRICS(input_records.collect()))

    publish:
    out = output
}

output {
    out {
        path "test_data/"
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
            "${samplename}.cram.crai",
            "${samplename}.per-base.bed.gz",
            "${samplename}.pre-base.bed.gz.csi"
        ]
    }
    return files
}

process CREATE_METRICS {
    input:
    inputs: Bag<Record>

    output:
    files("*")

    exec:
    define_metrics(
        file("${task.workDir}/TEST_RUN_SAV_data/multiqc_bclconvert_bysample.txt"),
        inputs,
        "Sample",
        [clusters: "clusters"]
    )

    define_metrics(
        file("${task.workDir}/TEST_RUN_data/multiqc_general_stats.txt"),
        inputs,
        "Sample",
        [
            coverage_percentage_20x: 'mosdepth-20_x_pc',
            coverage_percentage_40x: 'mosdepth-40_x_pc',
            samtools_mean_depth: 'samtools_coverage-meandepth'
        ]
    )


}

def define_metrics(
    file: Path,
    records: Bag<Record>,
    sample_column: String,
    settingsMap: Map<String,String>
) {
    def delimiter = file.extension == "csv" ? ',' : "\t"
    def settingKeys: Set<String> = settingsMap.keySet()
    def content: String = ([sample_column] + settingsMap.values().toList()).join(delimiter) + "\n"
    def validEntries = records
        .findAll { it -> settingKeys.intersect(it.test_settings?.keySet() ?: []).size() > 0 }
    
    if (validEntries.size() <= 0) {
        return
    }

    validEntries.each { it ->
        def text: String = "${it.samplename}"
        settingKeys.each { setting:String ->
            text += "${delimiter}${it.test_settings[setting] ?: ''}"
        }
        content += "${text}\n"
    }

    file.parent.mkdirs()
    file.text = content
}