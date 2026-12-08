// Flutter's engine artifacts (io.flutter) come from the repository the
// Flutter Gradle plugin adds after these two. Without the filter, Gradle
// asks Maven Central first, and a 429 from it there fails the build
// instead of falling through.
allprojects {
    repositories {
        google {
            content { excludeGroup("io.flutter") }
        }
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
