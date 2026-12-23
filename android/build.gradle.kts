// 1. ADD THIS PLUGINS BLOCK AT THE VERY TOP
plugins {
    id("com.android.application") apply false
    id("com.android.library") apply false
    // Remove the version here so it uses the 2.2.20 version it already has
    id("org.jetbrains.kotlin.android") apply false
    // Keep this one, as Google Services usually needs the version specified
    id("com.google.gms.google-services") version "4.4.1" apply false
}

// 2. YOUR EXISTING CODE STARTS HERE
allprojects {
    repositories {
        google()
        mavenCentral()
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