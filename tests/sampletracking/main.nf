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

    output = CREATE_METRICS(input_records.collect())

    publish:
    out = output
}

output {
    out {
        path "test_data/"
    }
}

process CREATE_METRICS {
    input:
    inputs: Bag<Record>

    output:
    files("*")

    exec:
    define_metrics(
        file("${task.workDir}/TEST_RUN_data/multiqc_ngsbits-sex-prediction-table.txt"),
        inputs,
        "Sample",
        [
            calculated_sex: "calculated_sex",
            sex_match_certainty: "sex_match_certainty"
        ]
    )

    define_metrics(
        file("${task.workDir}/TEST_RUN_data/multiqc_general_stats.txt"),
        inputs,
        "Sample",
        [crosscheck_status: 'picard-Crosschecks']
    )
}

def define_metrics(file: Path, records: Bag<Record>, sample_column: String, settingsMap: Map<String, String>) {
    def delimiter = file.extension == "csv" ? ',' : "\t"
    def settingKeys: Set<String> = settingsMap.keySet()
    def content: String = ([sample_column] + settingsMap.values().toList()).join(delimiter) + "\n"
    def validEntries = records.findAll { it -> settingKeys.intersect(it.test_settings?.keySet() ?: []).size() > 0 }

    if (validEntries.size() <= 0) {
        return null
    }

    validEntries.each { it ->
        def text: String = "${it.sample}"
        settingKeys.each { setting: String ->
            text += "${delimiter}${it.test_settings[setting] ?: ''}"
        }
        content += "${text}\n"
    }

    file.parent.mkdirs()
    file.text = content
    return null
}
