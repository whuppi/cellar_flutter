allprojects {
    repositories {
        google()
        // Flutter's engine artifacts (the group io.flutter) are in Flutter's
        // own repository, which its Gradle plugin adds after these two.
        // Maven Central never has them and limits requests per address, and
        // Gradle takes its "429 Too Many Requests" for a failure, not for
        // "not here", so a build on a shared CI address stops on a file it
        // would have found one repository later.
        mavenCentral {
            content { excludeGroup("io.flutter") }
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
