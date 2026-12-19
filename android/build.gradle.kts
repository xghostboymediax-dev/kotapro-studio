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

// Keep plugin modules on the same compileSdk as the app so AAR metadata checks pass.
fun Project.bumpLibraryCompileSdk() {
    extensions.findByType(com.android.build.gradle.LibraryExtension::class.java)?.let { library ->
        if ((library.compileSdk ?: 0) < 36) {
            library.compileSdk = 36
        }
    }
}

subprojects {
    if (state.executed) {
        bumpLibraryCompileSdk()
    } else {
        afterEvaluate { bumpLibraryCompileSdk() }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
