import groovy.transform.CompileDynamic
import groovy.yaml.YamlSlurper

import java.nio.file.Path

/**
  * A series of utility functions for testing.
  */
@CompileDynamic
class Utils {

    /* groovylint-disable-next-line FactoryMethodName */
    static Map<String,List> create_yaml_snap(Path samplesheets_dir, String outputDir) {
        def out = [:]
        samplesheets_dir.list().each { f ->
            if (!f.toString().endsWith('.yaml') && !f.toString().endsWith('.yml')) {
                def tag = f.toString().tokenize('/')[-1]
                out[tag] = [:]
                f.list().each { f2 ->
                    out[tag][f2.toString().tokenize("/")[-1]] = readYaml(f2, outputDir)
                }
            } else {
                out[f.toString().tokenize('/')[-1]] = readYaml(f, outputDir)
            }
        }
        return out
    }

    private static List readYaml(Path file, String outputDir) {
        return new YamlSlurper().parseText(file.text.replaceAll("${outputDir}/", '')) as List
    }

}
